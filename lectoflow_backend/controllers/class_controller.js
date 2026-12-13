const Class = require('../models/class_model');

// Get all classes
const getAllClasses = async (req, res) => {
    try {
        const classes = await Class.find();

        res.status(200).json(classes);
    } catch (error) {
        res.status(500).json({ message: error.message });
    }
};