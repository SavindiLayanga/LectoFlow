const Class = require('../models/class_model');
const ClassCounter = require('../models/class_counter_model');
const ClassSession = require('../models/class_session_model');
const Enrollment = require('../models/enrollment_model');
const Attendance = require('../models/attendance_model');
const Fee = require('../models/fee_model');

const generateClassId = async () => {
    const existingClasses = await Class.find({
        classId: /^C\d+$/i
    }).select('classId').lean();

    let maxNumber = 0;

    existingClasses.forEach((item) => {
        const number = parseInt(item.classId.substring(1), 10);

        if (!isNaN(number) && number > maxNumber) {
            maxNumber = number;
        }
    });

    const counter = await ClassCounter.findOneAndUpdate(
        { _id: 'classId' },
        [
            {
                $set: {
                    seq: {
                        $add: [
                            {
                                $max: [
                                    { $ifNull: ['$seq', 0] },
                                    maxNumber
                                ]
                            },
                            1
                        ]
                    }
                }
            }
        ],
        {
            new: true,
            upsert: true,
            updatePipeline: true
        }
    );

    return `C${String(counter.seq).padStart(3, '0')}`;
};

const getNextClassId = async (req, res) => {
    try {
        const nextClassId = await generateClassId();

        res.status(200).json({
            classId: nextClassId
        });
    } catch (error) {
        res.status(500).json({
            message: error.message
        });
    }
};

const getAllClasses = async (req, res) => {
    try {
        const classes = await Class.find();
        res.status(200).json(classes);
    } catch (error) {
        res.status(500).json({ message: error.message });
    }
};

const getClassById = async (req, res) => {
    try {
        if (req.params.id === 'next-id') {
            const nextClassId = await generateClassId();

            return res.status(200).json({
                classId: nextClassId
            });
        }

        if (!require('mongoose').Types.ObjectId.isValid(req.params.id)) {
            return res.status(400).json({
                message: 'Invalid Class ID'
            });
        }

        const classData = await Class.findById(req.params.id);

        if (!classData) {
            return res.status(404).json({
                message: 'Class not found'
            });
        }

        res.status(200).json(classData);

    } catch (error) {
        res.status(500).json({
            message: error.message
        });
    }
};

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

const addClass = async (req, res) => {
    try {
        let classId = req.body.classId;

        if (!classId || await Class.exists({ classId })) {
            classId = await generateClassId();
        }

        const newClass = new Class({
            ...req.body,
            classId: classId
        });

        const savedClass = await newClass.save();

        res.status(201).json(savedClass);
    } catch (error) {
        res.status(400).json({
            message: error.message
        });
    }
};

const updateClass = async (req, res) => {
    try {
        const { classId, ...updateData } = req.body;

        const updatedClass = await Class.findByIdAndUpdate(
            req.params.id,
            updateData,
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

module.exports = {
    getNextClassId,
    getAllClasses,
    getClassById,
    getClassByClassId,
    addClass,
    updateClass,
    deleteClass
};
