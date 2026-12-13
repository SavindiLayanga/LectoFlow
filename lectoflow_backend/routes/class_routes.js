const express =  required('express');

const router = express.Router();

const {
    getAllClasses,
    getClassById,
    addClass,
    updateClass,
    deleteClass
} = require('../controllers/class_controller');

module.exports = router;