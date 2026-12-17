
const Enrollment = require('../models/enrollment_model');
const Student = require('../models/student_model');
const Class = require('../models/class_model');

// Get all enrollments
const getAllEnrollments = async (req, res) => {
    try {
        const enrollments = await Enrollment.find()
            .populate('studentId')
            .populate('classId');

        res.status(200).json(enrollments);
    } catch (error) {
        res.status(500).json({ message: error.message });
    }
};

// Get enrollments by student
const getEnrollmentsByStudent = async (req, res) => {
    try {
        const enrollments = await Enrollment.find({
            studentId: req.params.studentId
        }).populate('classId');

        res.status(200).json(enrollments);
    } catch (error) {
        res.status(500).json({ message: error.message });
    }
};

// Get enrollments by class

const getEnrollmentsByClass = async (req, res) => {
    try {
        const enrollments = await Enrollment.find({
            classId: req.params.classId,
            status: 'Active'
        })
            .populate('studentId', 'studentName studentId')
            .sort({ enrollmentDate: 1 });

        const validEnrollments = enrollments.filter(
            enrollment => enrollment.studentId !== null
        );

        res.status(200).json(validEnrollments);
    } catch (error) {
        res.status(500).json({
            message: error.message
        });
    }
};

// Add new enrollment
const addEnrollment = async (req, res) => {
    try {
        const { studentId, classId } = req.body;

        if (!studentId || !classId) {
            return res.status(400).json({
                message: 'Student ID and Class ID are required'
            });
        }

        const student = await Student.findById(studentId);
        const classData = await Class.findById(classId);

        if (!student) {
            return res.status(404).json({
                message: 'Student not found'
            });
        }

        if (!classData) {
            return res.status(404).json({
                message: 'Class not found'
            });
        }

        const newEnrollment = new Enrollment({
            studentId,
            classId
        });

        const savedEnrollment = await newEnrollment.save();

        res.status(201).json(savedEnrollment);
    } catch (error) {
        if (error.code === 11000) {
            return res.status(400).json({
                message: 'Student is already enrolled in this class'
            });
        }

        res.status(400).json({ message: error.message });
    }
};

// Update enrollment
const updateEnrollment = async (req, res) => {
    try {
        const updatedEnrollment = await Enrollment.findByIdAndUpdate(
            req.params.id,
            req.body,
            { new: true, runValidators: true }
        );

        if (!updatedEnrollment) {
            return res.status(404).json({
                message: 'Enrollment not found'
            });
        }

        res.status(200).json(updatedEnrollment);
    } catch (error) {
        res.status(400).json({ message: error.message });
    }
};

// Delete enrollment
const deleteEnrollment = async (req, res) => {
    try {
        const deletedEnrollment = await Enrollment.findByIdAndDelete(
            req.params.id
        );

        if (!deletedEnrollment) {
            return res.status(404).json({
                message: 'Enrollment not found'
            });
        }

        res.status(200).json({
            message: 'Enrollment deleted successfully'
        });
    } catch (error) {
        res.status(500).json({ message: error.message });
    }
};

module.exports = {
    getAllEnrollments,
    getEnrollmentsByStudent,
    getEnrollmentsByClass,
    addEnrollment,
    updateEnrollment,
    deleteEnrollment
};
