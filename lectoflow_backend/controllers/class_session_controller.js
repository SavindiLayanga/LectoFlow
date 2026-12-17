const ClassSession = require('../models/class_session_model');
const Class = require('../models/class_model');

const getAllSessions = async (req, res) => {
    try {
        const sessions = await ClassSession.find()
            .populate('classId')
            .sort({ sessionDate: 1 });

        res.status(200).json(sessions);

    } catch (error) {
        res.status(500).json({ message: error.message });
    }
};

const getSessionsByClass = async (req, res) => {
    try {
        const sessions = await ClassSession.find({
            classId: req.params.classId
        }).sort({ sessionDate: 1 });

        res.status(200).json(sessions);

    } catch (error) {
        res.status(500).json({ message: error.message });
    }
};

const getTodaySessions = async (req, res) => {
    try {
        const today = new Date();
        const startDate = new Date(today);
        startDate.setHours(0, 0, 0, 0);

        const endDate = new Date(startDate);
        endDate.setDate(endDate.getDate() + 1);

        const sessions = await ClassSession.find({
            sessionDate: {
                $gte: startDate,
                $lt: endDate
            }
        })
            .populate('classId')
            .sort({ startTime: 1 });

        res.status(200).json(sessions);

    } catch (error) {
        res.status(500).json({ message: error.message });
    }
};

const addSession = async (req, res) => {
    try {
        const { classId, sessionDate, startTime, endTime } = req.body;

        if (!classId || !sessionDate || !startTime || !endTime) {
            return res.status(400).json({
                message: 'All fields are required'
            });
        }

        const classData = await Class.findById(classId);

        if (!classData) {
            return res.status(404).json({
                message: 'Class not found'
            });
        }

        const newSession = new ClassSession({
            classId,
            sessionDate,
            startTime,
            endTime
        });

        const savedSession = await newSession.save();

        res.status(201).json(savedSession);

    } catch (error) {
        res.status(400).json({ message: error.message });
    }
};

const updateSession = async (req, res) => {
    try {
        const updatedSession = await ClassSession.findByIdAndUpdate(
            req.params.id,
            req.body,
            { new: true, runValidators: true }
        );

        if (!updatedSession) {
            return res.status(404).json({
                message: 'Session not found'
            });
        }

        res.status(200).json(updatedSession);

    } catch (error) {
        res.status(400).json({ message: error.message });
    }
};

const deleteSession = async (req, res) => {
    try {
        const deletedSession = await ClassSession.findByIdAndDelete(
            req.params.id
        );

        if (!deletedSession) {
            return res.status(404).json({
                message: 'Session not found'
            });
        }

        res.status(200).json({
            message: 'Session deleted successfully'
        });

    } catch (error) {
        res.status(500).json({ message: error.message });
    }
};

//export functions
module.exports = {
    getAllSessions,
    getSessionsByClass,
    getTodaySessions,
    addSession,
    updateSession,
    deleteSession,
};