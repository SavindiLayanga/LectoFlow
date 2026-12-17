const Class = require('../models/class_model');
const ClassSession = require('../models/class_session_model');
const Enrollment = require('../models/enrollment_model');
const Attendance = require('../models/attendance_model');
const Fee = require('../models/fee_model');

// Get all classes
const getAllClasses = async (req, res) => {
    try {
        const classes = await Class.find();
        res.status(200).json(classes);
    } catch (error) {
        res.status(500).json({ message: error.message });
    }
};

// Get one class by mongoID
const getClassById = async (req, res) => {
    try {
        const classData = await Class.findById(req.params.id);

        if (!classData) {
            return res.status(404).json({
                message: 'Class not found'
            });
        }

        res.status(200).json(classData);
    } catch (error) {
        res.status(500).json({ message: error.message });
    }
};

//get one class by class id
const getClassByClassId = async (req, res) => {
    try {
        const classData = await Class.findOne({
            classId: req.params.classId
        });

        if (!classData) {
            return res.status(404).json({
                message: 'Class not found'
            });
        }
        res.status(200).json(classData);
    } catch (error) {
        res.status(500).json({ message: error.message });
    }
};

// Add new class
const addClass = async (req, res) => {
    try {
        const newClass = new Class(req.body);
        const savedClass = await newClass.save();

        res.status(201).json(savedClass);
    } catch (error) {
        res.status(400).json({ message: error.message });
    }
};

// Update class
const updateClass = async (req, res) => {
    try {
        const updatedClass = await Class.findByIdAndUpdate(
            req.params.id,
            req.body,
            { new: true, runValidators: true }
        );

        if (!updatedClass) {
            return res.status(404).json({
                message: 'Class not found'
            });
        }

        res.status(200).json(updatedClass);
    } catch (error) {
        res.status(400).json({ message: error.message });
    }
};

// Delete class
const deleteClass = async (req, res) => {
    try {
        const classId = req.params.id;

        const classData = await Class.findById(classId);

        if (!classData) {
            return res.status(404).json({
                message: 'Class not found'
            });
        }

        const [sessions, enrollments, attendance, fees] =
            await Promise.all([
                ClassSession.exists({ classId }),
                Enrollment.exists({ classId }),
                Attendance.exists({ classId }),
                Fee.exists({ classId })
            ]);

        if (sessions || enrollments || attendance || fees) {
            return res.status(400).json({
                message: 'Cannot delete this class because related records exist'
            });
        }

        await Class.findByIdAndDelete(classId);

        res.status(200).json({
            message: 'Class deleted successfully'
        });

    } catch (error) {
        res.status(500).json({
            message: error.message
        });
    }
};

// Export functions
module.exports = {
    getAllClasses,
    getClassById,
    getClassByClassId,
    addClass,
    updateClass,
    deleteClass
};
