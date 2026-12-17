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

//export functions
module.exports = {
    getAllSessions,
    getSessionsByClass,
};