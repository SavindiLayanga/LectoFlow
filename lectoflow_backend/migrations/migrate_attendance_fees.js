require('dotenv').config();

const mongoose = require('mongoose');

const Attendance = require('../models/attendance_model');
const Fee = require('../models/fee_model');
const ClassSession = require('../models/class_session_model');
const Class = require('../models/class_model');

async function migrateAttendanceAndFees() {
    try {
        await mongoose.connect(process.env.MONGO_URI);

        console.log('MongoDB connected successfully!');

        // Find the old Software Engineering session
       const softwareEngineeringClass = await mongoose.model('Class').findOne({
            classId: 'SE001'
        });

        if (!softwareEngineeringClass) {
            throw new Error('Software Engineering class not found!');
        }

        const session = await ClassSession.findOne({
            classId: softwareEngineeringClass._id,
            date: '2026-12-15'
        });

        if (!session) {
            throw new Error('Software Engineering session not found!');
        }

        console.log('Session found:', session._id);

        // Migrate Attendance records
        const attendanceResult = await Attendance.updateMany(
            {
                classId: session.classId,
                date: {
                    $gte: new Date('2026-12-14T18:30:00.000Z'),
                    $lt: new Date('2026-12-15T18:30:00.000Z')
                },
                sessionId: { $exists: false }
            },
            {
                $set: { sessionId: session._id }
            }
        );

        console.log(
            'Attendance migrated:',
            attendanceResult.modifiedCount
        );

        // Migrate Fee records
        const feeResult = await Fee.updateMany(
            {
                classId: session.classId,
                date: {
                    $gte: new Date('2026-12-15T00:00:00.000Z'),
                    $lt: new Date('2026-12-16T00:00:00.000Z')
                },
                sessionId: { $exists: false }
            },
            {
                $set: { sessionId: session._id }
            }
        );

        console.log(
            'Fees migrated:',
            feeResult.modifiedCount
        );

        console.log('--------------------------');
        console.log('Attendance migration completed!');
        console.log('Fee migration completed!');

    } catch (error) {
        console.log('Migration failed!');
        console.log(error.message);

    } finally {
        await mongoose.disconnect();
    }
}

migrateAttendanceAndFees();
