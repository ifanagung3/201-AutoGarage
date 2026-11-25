#!/usr/bin/env python3
"""Checks the unified Android/iOS Firestore rules against demo-autogarage emulators."""
import datetime
import json
import urllib.error
import urllib.request
import uuid

PROJECT = 'demo-autogarage'
AUTH = 'http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1'
AUTH_EMULATOR = f'http://127.0.0.1:9099/emulator/v1/projects/{PROJECT}'
DB = f'http://127.0.0.1:8080/v1/projects/{PROJECT}/databases/(default)/documents'
PREFIX = f'projects/{PROJECT}/databases/(default)/documents'
PASSWORD = 'LocalTest123!'


def request(url, method='GET', body=None, token=None, expected=200):
    headers = {'Content-Type': 'application/json'}
    if token:
        headers['Authorization'] = f'Bearer {token}'
    req = urllib.request.Request(url, method=method, headers=headers,
                                 data=None if body is None else json.dumps(body).encode())
    try:
        with urllib.request.urlopen(req, timeout=30) as response:
            status, data = response.status, response.read()
    except urllib.error.HTTPError as error:
        status, data = error.code, error.read()
    assert status == expected, f'{method} {url}: expected {expected}, got {status}: {data.decode()}'
    return json.loads(data) if data else {}


def verify_email(account):
    """Verify an emulator account via OOB code and return a fresh verified ID token."""
    request(f'{AUTH}/accounts:sendOobCode?key=local-only', 'POST', {
        'requestType': 'VERIFY_EMAIL',
        'idToken': account['idToken'],
    })
    oob_list = request(f'{AUTH_EMULATOR}/oobCodes', 'GET').get('oobCodes', [])
    matches = [c for c in oob_list if c.get('email') == account['email']
               and c.get('requestType') == 'VERIFY_EMAIL']
    assert matches, f"No VERIFY_EMAIL oobCode found for {account['email']}"
    request(f'{AUTH}/accounts:update?key=local-only', 'POST', {
        'oobCode': matches[-1]['oobCode'],
    })
    refreshed = request(f'{AUTH}/accounts:signInWithPassword?key=local-only', 'POST', {
        'email': account['email'],
        'password': PASSWORD,
        'returnSecureToken': True,
    })
    account['idToken'] = refreshed['idToken']
    return account


def signup(verified=True):
    account = request(f'{AUTH}/accounts:signUp?key=local-only', 'POST', {
        'email': f'github-sync-{uuid.uuid4().hex}@example.test',
        'password': PASSWORD, 'returnSecureToken': True,
    })
    return verify_email(account) if verified else account


def value(data):
    if data is None:
        return {'nullValue': None}
    if isinstance(data, bool):
        return {'booleanValue': data}
    if isinstance(data, int):
        return {'integerValue': str(data)}
    if isinstance(data, float):
        return {'doubleValue': data}
    if isinstance(data, datetime.datetime):
        return {'timestampValue': data.isoformat().replace('+00:00', 'Z')}
    return {'stringValue': data}


def write(path, data, token, expected=200, merge=False):
    update = {'update': {'name': f'{PREFIX}/{path}',
                         'fields': {k: value(v) for k, v in data.items()}}}
    if merge:
        update['updateMask'] = {'fieldPaths': list(data)}
    return request(f'{DB}:commit', 'POST', {'writes': [update]}, token, expected)


def main():
    unverified = signup(verified=False)
    owner, other = signup(verified=True), signup(verified=True)
    token, uid = owner['idToken'], owner['localId']
    profile = f'users/{uid}'
    unverified_profile = f"users/{unverified['localId']}"
    vehicle = f'vehicles/local-test-{uuid.uuid4().hex}'
    now = datetime.datetime.now(datetime.timezone.utc)

    # Unverified user may provision own profile, but cannot write vehicles or read promos.
    write(unverified_profile, {'name': 'Unverified User', 'email': unverified['email'],
                               'phone': '', 'address': '', 'role': 'user',
                               'profileCompleted': False, 'createdAt': now}, unverified['idToken'])
    write(f'vehicles/unverified-{uuid.uuid4().hex}', {
        'userId': unverified['localId'], 'brand': 'Honda', 'model': 'Brio',
        'platNumber': 'B 9999 UV', 'year': 2022, 'kilometer': 10000,
    }, unverified['idToken'], expected=403)
    request(f'{DB}/promos', token=unverified['idToken'], expected=403)
    print('PASS: unverified account can provision own profile but is blocked from operational collections')

    write(profile, {'name': 'Local Test', 'email': owner['email'], 'phone': '',
                    'address': '', 'role': 'user', 'profileCompleted': False,
                    'createdAt': now}, token)
    write(profile, {'phone': '08123456789', 'address': 'Alamat Uji',
                    'profileCompleted': True}, token, merge=True)
    write(vehicle, {'userId': uid, 'brand': 'Toyota', 'model': 'Avanza',
                    'platNumber': 'B 1234 XYZ', 'year': 2022, 'kilometer': 35000}, token)
    saved = request(f'{DB}/{vehicle}', token=token)
    assert saved['fields']['platNumber']['stringValue'] == 'B 1234 XYZ'
    result = request(f'{DB}:runQuery', 'POST', {'structuredQuery': {
        'from': [{'collectionId': 'vehicles'}],
        'where': {'fieldFilter': {'field': {'fieldPath': 'userId'},
                                 'op': 'EQUAL', 'value': value(uid)}}}}, token)
    assert len([entry for entry in result if 'document' in entry]) == 1
    print('PASS: verified registration, profile completion, vehicle save/read/owner query')

    # Address subcollection + notification preference sync (Android & iOS unified schema)
    address_path = f'{profile}/addresses/addr-{uuid.uuid4().hex}'
    write(address_path, {'label': 'Rumah', 'fullAddress': 'Jl. Bengkel No. 201',
                         'createdAt': now}, token)
    write(address_path, {'label': 'Kantor', 'fullAddress': 'Jl. Sudirman No. 5',
                         'updatedAt': now}, token, merge=True)
    assert request(f'{DB}/{address_path}', token=token)['fields']['label']['stringValue'] == 'Kantor'
    request(f'{DB}/{address_path}', token=other['idToken'], expected=403)
    request(f'{DB}/{address_path}', 'DELETE', token=token)
    write(profile, {'notificationsEnabled': False, 'updatedAt': now}, token, merge=True)
    assert request(f'{DB}/{profile}', token=token)['fields']['notificationsEnabled']['booleanValue'] is False
    print('PASS: users/{uid}/addresses CRUD + notificationsEnabled sync work and deny other users')

    # Vehicle update + Update Bypass / DoS / schema pollution rejection
    write(vehicle, {'model': 'Innova'}, token, merge=True)
    assert request(f'{DB}/{vehicle}', token=token)['fields']['model']['stringValue'] == 'Innova'
    write(vehicle, {'model': 'X' * 200}, token, expected=403, merge=True)
    write(vehicle, {'extraField': 'hack'}, token, expected=403, merge=True)
    for forbidden in [None, other['idToken']]:
        request(f'{DB}/{vehicle}', token=forbidden, expected=403)
        request(f'{DB}/{vehicle}', 'DELETE', token=forbidden, expected=403)
    write(profile, {'role': 'admin'}, token, expected=403, merge=True)
    write(profile, {'name': 'A' * 200}, token, expected=403, merge=True)
    print('PASS: vehicle update; oversize/pollution/cross-account/role-escalation denied')

    booking = f'bookings/local-test-{uuid.uuid4().hex}'
    booking_data = {
        'userId': uid, 'userName': 'Local Test', 'userPhone': '08123456789',
        'vehicleName': 'Toyota Innova', 'vehiclePlat': 'B 1234 XYZ',
        'vehicleYear': 2022, 'vehicleKm': 35000, 'serviceName': 'Servis Berkala',
        'bookingDate': now + datetime.timedelta(days=1), 'bookingTime': '09:00 WIB',
        'estimatedCost': 350000.0, 'status': 'Menunggu', 'currentStep': 1,
        'totalSteps': 5, 'notes': None, 'createdAt': now,
    }
    write(booking, booking_data, token)
    assert request(f'{DB}/{booking}', token=token)['fields']['status']['stringValue'] == 'Menunggu'
    request(f'{DB}/{booking}', token=other['idToken'], expected=403)
    write(booking, {'status': 'Dibatalkan', 'currentStep': 0}, token, merge=True)
    print('PASS: latest booking model saves, reads, denies other users and cancels')

    # Self-delete user profile (account deletion flow) while unverified/other denied
    request(f'{DB}/{profile}', 'DELETE', token=other['idToken'], expected=403)
    request(f'{DB}/{unverified_profile}', 'DELETE', token=unverified['idToken'], expected=403)
    request(f'{DB}/{profile}', 'DELETE', token=token)
    request(f'{DB}/{unverified_profile}', 'DELETE', token='owner')
    request(f'{DB}/{vehicle}', 'DELETE', token=token)
    for account in [unverified, owner, other]:
        request(f'{AUTH}/accounts:delete?key=local-only', 'POST', {'idToken': account['idToken']})
    print('PASS: verified customer self-delete, vehicle deletion, and temporary Auth user cleanup')
    print('All local integration checks passed.')


if __name__ == '__main__':
    main()
