// Уязвимые варианты запросов разобраны в отчёте.

async function loginSafe(client, username, password) {
  return client.query({
    text: `SELECT user_id, username, role_name
           FROM injection_lab.users
           WHERE username = $1 AND password_plain = $2`,
    values: [username, password]
  });
}

async function findTasksByStatusSafe(client, status) {
  return client.query(
    `SELECT task_id,title,status,priority
     FROM injection_lab.tasks WHERE status = $1`,
    [status]
  );
}

const ALLOWED_FIELDS = Object.freeze({
  created_at: 'created_at',
  priority: 'priority',
  title: 'title',
  status: 'status'
});
const ALLOWED_DIRECTIONS = Object.freeze({ asc: 'ASC', desc: 'DESC' });

async function listTasksSafe(client, sortField, sortDirection) {
  const field = Object.hasOwn(ALLOWED_FIELDS, sortField)
    ? ALLOWED_FIELDS[sortField]
    : 'created_at';
  const direction = Object.hasOwn(ALLOWED_DIRECTIONS, String(sortDirection).toLowerCase())
    ? ALLOWED_DIRECTIONS[String(sortDirection).toLowerCase()]
    : 'DESC';

  // Сортировка использует только значения из белого списка.
  const sql = `SELECT task_id,title,priority,created_at,status
               FROM injection_lab.tasks ORDER BY ${field} ${direction}`;
  return client.query(sql);
}

// Фильтры передаются параметрами, сортировка выбирается из белого списка.
async function searchTasksSafe(client, status, priority, sortField, sortDirection) {
  const field = Object.hasOwn(ALLOWED_FIELDS, sortField)
    ? ALLOWED_FIELDS[sortField]
    : 'created_at';
  const direction = Object.hasOwn(ALLOWED_DIRECTIONS, String(sortDirection).toLowerCase())
    ? ALLOWED_DIRECTIONS[String(sortDirection).toLowerCase()]
    : 'DESC';
  return client.query({
    text: `SELECT task_id,title,priority,created_at,status
           FROM injection_lab.tasks
           WHERE ($1::text IS NULL OR status=$1)
             AND ($2::text IS NULL OR priority=$2)
           ORDER BY ${field} ${direction}`,
    values: [status ?? null, priority ?? null]
  });
}

module.exports = { loginSafe, findTasksByStatusSafe, listTasksSafe, searchTasksSafe };
