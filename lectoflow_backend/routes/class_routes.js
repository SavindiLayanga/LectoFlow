const express =  required('express');

const router = express.Router();

const {
    getAllClasses,
    getClassById,
    addClass,
    updateClass,
    deleteClass
} = require('../controllers/class_controller');

// Get all classes
router.get('/', getAllClasses);

// Get one class
router.get('/:id', getClassById);

// Add new class
router.post('/', addClass);

// Update class
router.put('/:id', updateClass);

// Delete class
router.delete('/:id', deleteClass);

module.exports = router;