#!/usr/bin/env python3
"""Disposable admin authorization and management checks, local demo emulator only."""
import datetime
import uuid
from test_firebase_local import AUTH, DB, request, signup, write, value


def main():
    accounts, paths = [], []
    try:
        admin, customer = signup(), signup()
        accounts.extend([admin, customer])
        admin_token = admin['idToken']
        customer_token = customer['idToken']
        now = datetime.datetime.now(datetime.timezone.utc)
        for account in accounts:
            path = f"users/{account['localId']}"
            paths.append(path)
            write(path, {'name': 'Temporary Admin Test', 'email': account['email'],
                         'role': 'user', 'phone': '', 'address': '',
                         'profileCompleted': True, 'createdAt': now}, account['idToken'])

        admin_path = paths[0]
        # The emulator's documented owner token bootstraps ONLY the disposable
        # local test administrator. It is never an application credential.
        write(admin_path, {'role': 'admin'}, 'owner', merge=True)
        saved = request(f'{DB}/{admin_path}', token=admin_token)
        assert saved['fields']['role']['stringValue'] == 'admin'
        request(f'{DB}/users', token=admin_token)
        request(f'{DB}/users', token=customer_token, expected=403)
        write(paths[1], {'role': 'admin'}, customer_token, expected=403, merge=True)
        print('PASS: admin profile recognized; customer listing and self-promotion denied')

        booking = f'bookings/admin-test-{uuid.uuid4().hex}'
        paths.append(booking)
        write(booking, {
            'userId': customer['localId'], 'userName': 'Local Customer',
            'userPhone': '08123456789', 'vehicleName': 'Toyota Avanza',
            'vehiclePlat': 'B 1234 XYZ', 'vehicleYear': 2022, 'vehicleKm': 35000,
            'serviceName': 'Servis Berkala', 'bookingDate': now + datetime.timedelta(days=1),
            'bookingTime': '09:00 WIB', 'estimatedCost': 350000.0,
            'status': 'Menunggu', 'currentStep': 1, 'totalSteps': 5,
            'notes': None, 'createdAt': now,
        }, customer_token)
        request(f'{DB}/bookings', token=admin_token)
        request(f'{DB}/bookings', token=customer_token, expected=403)
        write(booking, {'estimatedCost': 450000.0}, admin_token, merge=True)
        write(booking, {'status': 'Proses Pengecekan', 'currentStep': 2}, admin_token, merge=True)
        saved = request(f'{DB}/{booking}', token=customer_token)
        assert saved['fields']['estimatedCost']['doubleValue'] == 450000.0
        assert saved['fields']['currentStep']['integerValue'] == '2'
        write(booking, {'estimatedCost': 1.0}, customer_token, expected=403, merge=True)
        print('PASS: admin booking list, cost and service updates; customer changes denied')

        promo = f'promos/admin-test-{uuid.uuid4().hex}'
        paths.append(promo)
        write(promo, {'title': 'Local Test', 'code': 'LOCALTEST', 'isActive': True}, admin_token)
        request(f'{DB}/{promo}', token=customer_token)
        write(promo, {'isActive': False}, customer_token, expected=403, merge=True)
        write(promo, {'isActive': False}, admin_token, merge=True)
        request(f'{DB}/{promo}', 'DELETE', token=admin_token)
        paths.remove(promo)
        request(f'{DB}/{booking}', 'DELETE', token=admin_token)
        paths.remove(booking)
        print('PASS: admin promo create/update/delete and booking delete')
        print('All admin emulator checks passed.')
    finally:
        # Remove only documents/accounts this test created, including on failure.
        for path in reversed(paths):
            try:
                request(f'{DB}/{path}', 'DELETE', token='owner')
            except Exception as error:
                print(f'Local fixture cleanup failed: {type(error).__name__}')
        for account in accounts:
            try:
                request(f'{AUTH}/accounts:delete?key=local-only', 'POST', {'idToken': account['idToken']})
            except Exception as error:
                print(f'Local Auth cleanup failed: {type(error).__name__}')


if __name__ == '__main__':
    main()
