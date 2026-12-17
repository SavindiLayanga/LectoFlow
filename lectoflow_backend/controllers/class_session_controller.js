
const ClassSession = require('../models/class_session_model');
const Class = require('../models/class_model');

// Get all sessions
const getAllSessions = async (req, res) => {
    try {
        const sessions = await ClassSession.find()
            .populate('classId')
            .sort({ date: 1, startTime: 1 });

        res.status(200).json(sessions);

    } catch (error) {
        res.status(500).json({ message: error.message });
    }
};

// Get sessions by class
const getSessionsByClass = async (req, res) => {
    try {
        const sessions = await ClassSession.find({
            classId: req.params.classId
        }).sort({ date: 1, startTime: 1 });

        res.status(200).json(sessions);

    } catch (error) {
        res.status(500).json({ message: error.message });
    }
};

// Get today's sessions (Sri Lanka time)
const getTodaySessions = async (req, res) => {
    try {
        const today = new Intl.DateTimeFormat('en-CA', {
            timeZone: 'Asia/Colombo',
            year: 'numeric',
            month: '2-digit',
            day: '2-digit'
        }).format(new Date());

        const sessions = await ClassSession.find({
            date: today
        })
            .populate('classId')
            .sort({ startTime: 1 });

        res.status(200).json(sessions);

    } catch (error) {
        res.status(500).json({ message: error.message });
    }
};

// Add new session
const addSession = async (req, res) => {
    try {
        const { classId, date, startTime, endTime } = req.body;

        if (!classId || !date || !startTime || !endTime) {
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
            date,
            startTime,
            endTime
        });

        const savedSession = await newSession.save();

        res.status(201).json(savedSession);

    } catch (error) {
        res.status(400).json({ message: error.message });
    }
};

// Update session
const updateSession = async (req, res) => {
    try {
        const { date, startTime, endTime, status } = req.body;

        const updatedSession = await ClassSession.findByIdAndUpdate(
            req.params.id,
            { date, startTime, endTime, status },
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

// Delete session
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

module.exports = {
    getAllSessions,
    getSessionsByClass,
    getTodaySessions,
    addSession,
    updateSession,
    deleteSession
};
