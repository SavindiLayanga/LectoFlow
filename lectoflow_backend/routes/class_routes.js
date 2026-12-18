const express = require('express');
const router = express.Router();

const {
  getNextClassId,
  getAllClasses,
  getClassById,
  getClassByClassId,
  addClass,
  updateClass,
  deleteClass
} = require('../controllers/class_controller');

// Specific routes first
router.get('/next-id', getNextClassId);
router.get('/id/:classId', getClassByClassId);

// General routes after specific routes
router.get('/', getAllClasses);
router.get('/:id', getClassById);

router.post('/', addClass);
router.put('/:id', updateClass);
router.delete('/:id', deleteClass);

module.exports = router;