require('dotenv').config();

const mongoose = require('mongoose');
const Class = require('../models/class_model');
const ClassSession = require('../models/class_session_model');

async function migrateClassSessions() {
    try {
        await mongoose.connect(process.env.MONGO_URI);

        console.log('MongoDB connected successfully!');

        const classes = await Class.find().lean();

        let migratedCount = 0;
        let skippedCount = 0;

        for (const classData of classes) {

            // Check whether old schedule fields exist
            if (
                !classData.classDate ||
                !classData.startTime ||
                !classData.endTime
            ) {
                console.log(
                    `Skipped: ${classData.className} - Schedule details not found`
                );
                skippedCount++;
                continue;
            }

            // Convert date to Sri Lankan local date
            const sessionDate = new Date(
                `${classData.classDate}T00:00:00+05:30`
            );

            // Check whether session already exists
            const existingSession = await ClassSession.findOne({
                classId: classData._id,
                sessionDate: sessionDate
            });

            if (existingSession) {
                console.log(
                    `Already exists: ${classData.className}`
                );
                skippedCount++;
                continue;
            }

            // Create new session
            const newSession = new ClassSession({
                classId: classData._id,
                sessionDate: sessionDate,
                startTime: classData.startTime,
                endTime: classData.endTime,
                status: 'Upcoming'
            });

            await newSession.save();

            console.log(
                `Migrated: ${classData.className}`
            );

            migratedCount++;
        }

        console.log('--------------------------');
        console.log(`Migrated: ${migratedCount}`);
        console.log(`Skipped: ${skippedCount}`);
        console.log('Migration completed!');

    } catch (error) {
        console.log('Migration failed!');
        console.log(error.message);

    } finally {
        await mongoose.disconnect();
    }
}

migrateClassSessions();
