const Student = require('../models/student_model');
const Counter = require('../models/counter_model');
const Enrollment = require('../models/enrollment_model');
const Attendance = require('../models/attendance_model');
const Fee = require('../models/fee_model');

// Get all students
const getAllStudents = async (req, res) => {
    try {
        const students = await Student.find();

        res.status(200).json(students);
    } catch (error) {
        res.status(500).json({ message: error.message });
    }
};

// Get one student
const getStudentById = async (req, res) => {
    try {
        const student = await Student.findById(req.params.id);

        if (!student) {
            return res.status(404).json({
                message: 'Student not found'
            });
        }

        res.status(200).json(student);
    } catch (error) {
        res.status(500).json({ message: error.message });
    }
};

// Generate Student ID
const generateStudentId = async () => {
    const existingStudents = await Student.find({
        studentId: /^ST\d+$/
    }).select('studentId');

    let maxSequence = 0;

    existingStudents.forEach((student) => {
        const number = parseInt(student.studentId.substring(2), 10);

        if (number > maxSequence) {
            maxSequence = number;
        }
    });

    await Counter.findOneAndUpdate(
        { _id: 'studentId' },
        { $max: { sequence: maxSequence } },
        { upsert: true, new: true }
    );

    const counter = await Counter.findOneAndUpdate(
        { _id: 'studentId' },
        { $inc: { sequence: 1 } },
        { new: true }
    );

    return `ST${String(counter.sequence).padStart(4, '0')}`;
};

// Add new student
const addStudent = async (req, res) => {
    try {
        const studentId = await generateStudentId();

        const newStudent = new Student({
            ...req.body,
            studentId
        });

        const savedStudent = await newStudent.save();

        res.status(201).json(savedStudent);
    } catch (error) {
        res.status(400).json({ message: error.message });
    }
};

// Update student
const updateStudent = async (req, res) => {
    try {
        const { studentId, ...updateData } = req.body;

        const updatedStudent = await Student.findByIdAndUpdate(
            req.params.id,
            updateData,
            { new: true, runValidators: true }
        );

        if (!updatedStudent) {
            return res.status(404).json({
                message: 'Student not found'
            });
        }

        res.status(200).json(updatedStudent);
    } catch (error) {
        res.status(400).json({ message: error.message });
    }
};

// Delete student

const deleteStudent = async (req, res) => {
    try {
        const studentId = req.params.id;

        const student = await Student.findById(studentId);

        if (!student) {
            return res.status(404).json({
                message: 'Student not found'
            });
        }

        const [enrollment, attendance, fee] = await Promise.all([
            Enrollment.exists({ studentId }),
            Attendance.exists({ studentId }),
            Fee.exists({ studentId })
        ]);

        if (enrollment || attendance || fee) {
            return res.status(400).json({
                message: 'Cannot delete this student because related records exist'
            });
        }

        await Student.findByIdAndDelete(studentId);

        res.status(200).json({
            message: 'Student deleted successfully'
        });

    } catch (error) {
        res.status(500).json({
            message: error.message
        });
    }
};

module.exports = {
    getAllStudents,
    getStudentById,
    addStudent,
    updateStudent,
    deleteStudent
};
