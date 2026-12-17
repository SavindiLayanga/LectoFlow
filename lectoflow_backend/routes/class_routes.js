const express =  require('express');

const router = express.Router();

const {
    getAllClasses,
    getClassById,
    getClassByClassId,
    addClass,
    updateClass,
    deleteClass
} = require('../controllers/class_controller');

// get all classes
router.get('/', getAllClasses);

// get class bu class id
router.get('/id/:classId', getClassByClassId);

// get one class by mongodb id
router.get('/:id', getClassById);

// add new class
router.post('/', addClass);

// update class
router.put('/:id', updateClass);

// delete class
router.delete('/:id', deleteClass);

module.exports = router;