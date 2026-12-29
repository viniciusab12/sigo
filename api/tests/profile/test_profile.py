from concurrent.futures import ThreadPoolExecutor

URL = "/v1/profile"


def count(database, user):
    return database.admin.execute(
        "select count(*) from pos.profiles where user_id = %s", [user.id]
    ).fetchone()[0]


def test_first_access_creates_the_profile(client, new_user, database):
    user = new_user()
    assert count(database, user) == 0
    first = client.get(URL, headers=user.headers)
    assert first.status_code == 200
    assert first.json() == {
        "timezone": "America/Sao_Paulo",
        "sleep_start": "23:00:00",
        "sleep_end": "07:00:00",
        "daily_limit_minutes": 180,
        "gap_minutes": 15,
        "block_min_minutes": 30,
        "block_max_minutes": 120,
        "guaranteed_block": True,
        "weight_urgency": 30,
        "weight_importance": 25,
        "weight_goal": 20,
        "weight_effort": 15,
        "weight_delay": 10,
    }
    assert client.get(URL, headers=user.headers).json() == first.json()
    assert count(database, user) == 1


def test_simultaneous_first_access_creates_one_profile(client, new_user, database):
    user = new_user()
    with ThreadPoolExecutor(10) as pool:
        codes = list(pool.map(lambda _: client.get(URL, headers=user.headers).status_code, range(10)))
    assert codes == [200] * 10
    assert count(database, user) == 1


def test_each_user_sees_only_their_own(client, new_user, database):
    """20 pedidos simultâneos de duas pessoas, com mais pedidos do que conexões."""
    a, b = new_user(), new_user()
    for user, gap in ((a, 11), (b, 22)):
        client.get(URL, headers=user.headers)
        database.admin.execute("update pos.profiles set gap_minutes = %s where user_id = %s", [gap, user.id])
    with ThreadPoolExecutor(20) as pool:
        seen = list(pool.map(lambda u: client.get(URL, headers=u.headers).json()["gap_minutes"], [a, b] * 10))
    assert seen == [11, 22] * 10


def test_deleted_account_must_sign_in_again(client, new_user, database):
    user = new_user()
    database.admin.execute("delete from auth.users where id = %s", [user.id])
    assert client.get(URL, headers=user.headers).status_code == 401
