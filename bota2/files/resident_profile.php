<?php
// ============================================================
// resident_profile.php  — Resident: View/update profile
// ============================================================
session_start();
require_once 'includes/db.php';
requireResidentLogin();

$residentId = $_SESSION['resident_id'];
$success = '';
$error   = '';

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $action = $_POST['action'] ?? '';

    if ($action === 'update_profile') {
        $phone      = trim($_POST['phone']      ?? '');
        $street     = trim($_POST['street']     ?? '');
        $zone       = trim($_POST['zone']       ?? '');
        $house      = trim($_POST['house']      ?? '');
        $occupation = trim($_POST['occupation'] ?? '');
        $workplace  = trim($_POST['workplace']  ?? '');

        dbExecute(
            "UPDATE residents SET phone=?, street_address=?, zone_purok=?, house_number=?,
             occupation=?, workplace=?, updated_at=NOW() WHERE id=?",
            [$phone, $street, $zone, $house, $occupation, $workplace, $residentId]
        );
        logActivity('Updated resident profile', 'Profile', 'resident');
        $success = 'Profile updated successfully.';
    }

    if ($action === 'change_password') {
        $current = $_POST['current_password'] ?? '';
        $new     = $_POST['new_password']     ?? '';
        $confirm = $_POST['confirm_password'] ?? '';

        $r = dbFetchOne("SELECT password_hash FROM residents WHERE id=?", [$residentId]);
        if (!password_verify($current, $r['password_hash'])) {
            $error = 'Current password is incorrect.';
        } elseif (strlen($new) < 8) {
            $error = 'New password must be at least 8 characters.';
        } elseif ($new !== $confirm) {
            $error = 'New passwords do not match.';
        } else {
            dbExecute(
                "UPDATE residents SET password_hash=? WHERE id=?",
                [password_hash($new, PASSWORD_BCRYPT), $residentId]
            );
            $success = 'Password updated successfully.';
        }
    }
}

$resident = dbFetchOne(
    "SELECT *, TIMESTAMPDIFF(YEAR,date_of_birth,CURDATE()) AS age FROM residents WHERE id=?",
    [$residentId]
);

// Household members
$members = dbFetchAll(
    "SELECT hm.* FROM household_members hm
     JOIN households h ON hm.household_id = h.id
     JOIN residents r  ON h.household_head = r.id
     WHERE r.id=?",
    [$residentId]
);
?>
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width,initial-scale=1">
  <title>My Profile — Barangay San Isidro</title>
  <link rel="stylesheet" href="assets/css/style.css">
  <?php renderThemeStyle(); ?>
</head>
<body>
<div class="app">
  <?php include 'includes/sidebar_resident.php'; ?>
  <main class="main">
    <div class="topbar">
      <div>
        <h3>My Profile</h3>
        <div class="text-muted">View and update your personal information</div>
      </div>
    </div>

    <?php if ($success): ?><div style="background:#dcfce7;color:#166534;padding:12px 16px;border-radius:8px;margin-bottom:16px"><?= htmlspecialchars($success) ?></div><?php endif; ?>
    <?php if ($error):   ?><div style="background:#fee2e2;color:#991b1b;padding:12px 16px;border-radius:8px;margin-bottom:16px"><?= htmlspecialchars($error) ?></div><?php endif; ?>

    <!-- Personal Information (read-only) -->
    <div class="card">
      <h3>Personal Information</h3>
      <div class="form-grid" style="gap:18px;margin-bottom:18px">
        <div class="form-group"><label>First Name</label><input type="text" value="<?= htmlspecialchars($resident['first_name']) ?>" readonly></div>
        <div class="form-group"><label>Last Name</label><input type="text" value="<?= htmlspecialchars($resident['last_name']) ?>" readonly></div>
        <div class="form-group"><label>Email</label><input type="email" value="<?= htmlspecialchars($resident['email']) ?>" readonly></div>
        <div class="form-group"><label>Barangay ID</label><input type="text" value="<?= htmlspecialchars($resident['barangay_id']) ?>" readonly></div>
        <div class="form-group"><label>Date of Birth</label><input type="date" value="<?= htmlspecialchars($resident['date_of_birth'] ?? '') ?>" readonly></div>
        <div class="form-group"><label>Age</label><input type="text" value="<?= htmlspecialchars($resident['age'] ?? '') ?>" readonly></div>
        <div class="form-group"><label>Gender</label><input type="text" value="<?= htmlspecialchars($resident['gender'] ?? '') ?>" readonly></div>
        <div class="form-group"><label>Status</label><input type="text" value="<?= htmlspecialchars($resident['status']) ?>" readonly></div>
      </div>
    </div>

    <!-- Editable Info -->
    <form method="POST">
      <input type="hidden" name="action" value="update_profile">
      <div class="card">
        <h3>Residence &amp; Employment <span style="font-size:13px;color:var(--primary);font-weight:400">(editable)</span></h3>
        <div class="form-grid" style="gap:18px">
          <div class="form-group"><label>Phone</label><input type="tel" name="phone" class="form-control" value="<?= htmlspecialchars($resident['phone'] ?? '') ?>" placeholder="09xx xxx xxxx"></div>
          <div class="form-group"><label>Street Address</label><input type="text" name="street" class="form-control" value="<?= htmlspecialchars($resident['street_address'] ?? '') ?>"></div>
          <div class="form-group">
            <label>Zone / Purok</label>
            <select name="zone" class="form-control">
              <option value="">Select...</option>
              <?php
              $puroks = dbFetchAll("SELECT name FROM puroks ORDER BY name");
              $zones  = $puroks ?: [['name'=>'Zone 1'],['name'=>'Zone 2'],['name'=>'Zone 3'],['name'=>'Zone 4']];
              foreach ($zones as $z) {
                  $sel = ($resident['zone_purok'] === $z['name']) ? 'selected' : '';
                  echo "<option value=\"".htmlspecialchars($z['name'])."\" $sel>".htmlspecialchars($z['name'])."</option>";
              }
              ?>
            </select>
          </div>
          <div class="form-group"><label>House Number</label><input type="text" name="house" class="form-control" value="<?= htmlspecialchars($resident['house_number'] ?? '') ?>"></div>
          <div class="form-group"><label>Occupation</label><input type="text" name="occupation" class="form-control" value="<?= htmlspecialchars($resident['occupation'] ?? '') ?>"></div>
          <div class="form-group"><label>Workplace</label><input type="text" name="workplace" class="form-control" value="<?= htmlspecialchars($resident['workplace'] ?? '') ?>"></div>
        </div>
        <button class="btn btn-primary" type="submit" style="margin-top:16px">💾 Save Changes</button>
      </div>
    </form>

    <!-- Household members -->
    <?php if ($members): ?>
    <div class="card">
      <h3>Household Members</h3>
      <div class="table-container">
        <table>
          <thead><tr><th>Name</th><th>Relation</th><th>Age</th><th>Status</th></tr></thead>
          <tbody>
            <?php foreach ($members as $m):
              $badge = $m['status']==='Verified'?'badge-success':'badge-info';
            ?>
            <tr>
              <td><?= htmlspecialchars($m['full_name']) ?></td>
              <td><?= htmlspecialchars($m['relation']) ?></td>
              <td><?= (int)$m['age'] ?></td>
              <td><span class="badge <?= $badge ?>"><?= htmlspecialchars($m['status']) ?></span></td>
            </tr>
            <?php endforeach; ?>
          </tbody>
        </table>
      </div>
    </div>
    <?php endif; ?>

    <!-- Change Password -->
    <form method="POST">
      <input type="hidden" name="action" value="change_password">
      <div class="card">
        <h3>Account Security</h3>
        <div class="form-grid">
          <div class="form-group"><label>Current Password</label><input type="password" name="current_password" class="form-control" placeholder="Enter current password"></div>
          <div class="form-group"><label>New Password</label><input type="password" name="new_password" class="form-control" placeholder="Min. 8 characters"></div>
          <div class="form-group"><label>Confirm New Password</label><input type="password" name="confirm_password" class="form-control" placeholder="Repeat new password"></div>
        </div>
        <button class="btn btn-secondary btn-sm" type="submit" style="margin-top:8px">🔒 Change Password</button>
      </div>
    </form>
  </main>
</div>
<script src="assets/js/app.js"></script>
</body>
</html>
