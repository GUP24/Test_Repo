CREATE PROCEDURE stage.sp_JobLogic_MPG_C04_COBRA_Mangrove_Participants
		(
				@intEmployersID  as int,   
				@intJobsID    as int,  
				@intLogLoadID  as int,  
				@intTestMode  as int,  
				@intAuditMode  as int,  
				@intTrackChanges  as int  
		)


AS


/******************************************************************
Purpose :	This Proc will run Job specific logic for the COBRA Participant
			data feed from MPG to Mangrove

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Gopala					12/16/2009	TD #3678 (BAEDI)

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 135
SET		@intJobsID 			= 1366
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_MPG_C04_COBRA_Mangrove_Participants] 		@intEmployersID, 
																		@intJobsID,
																		@intLogLoadID,
																		@intTestMode,
																		@intAuditMode,
																		@intTrackChanges
												
												
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 135
	SET		@intJobsID 			= 1366
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_MPG_C04_COBRA_Mangrove_Participants'
/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'Dynamic Mapping'

EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1
							


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
	Medical Coverage - Employee
*************************************************************************/
SET @varLogMsg = 'Update Fields for Medical Coverage - Employee'
		
UPDATE	DO
SET		[MedicalCoverageCode]	=	PDCC.[eeCoverageLevelsID],
		[ProductBAFFCode1] 		= 	PROD.[EmployerKey],
		[OptionBAFFCode1] 		= 	OPT.[EmployerKey],
		[MedicalCarrierID] 		= 	OPT.[EmployerKey],
		[MedicalStartDate] 		= 	PC.[CoverageBeginDate],
		[MedicalEndDate] 		= 	PDCC.[CoverageEndDate],
		[TableRecordIDMed] 		= 	PDCC.[TableRecordID]
FROM	DataOutMPGC04COBRAParticipants DO
		INNER JOIN Persons50 P
			ON 	P.[mapJobsID] 			= 	DO.[mapJobsID]
			AND	P.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN PersonDependentCobraCoverage45 PDCC
			ON	PDCC.[mapJobsID]		=	DO.[mapJobsID]
			AND PDCC.[PersonsID]		=	DO.[PersonsID]
			AND	PDCC.[DependentsID]		IS NULL
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID]			=	PDCC.[mapJobsID]
			AND	PC.[PersonsID]			=	PDCC.[PersonsID]
			AND PC.[ProductsID]			=	PDCC.[ProductsID]
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID]		=	PDCC.[EmployersID]
			AND	PROD.[ProductsID] 		= 	PDCC.[ProductsID]
			AND	PROD.[EmployerKey]		=	'1'
		INNER JOIN camOptions AS OPT
			ON 	OPT.[EmployersID]		=	PDCC.[EmployersID]
			AND	OPT.[ProductsID] 		=	PDCC.[ProductsID]
			AND OPT.[OptionsID] 		= 	PDCC.[OptionsID]
			AND	OPT.[EmployerKey]		!=	'99'
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
	Medical Coverage - Dependents
*************************************************************************/
SET @varLogMsg = 'Update Fields for Medical Coverage - Dependents'
		
UPDATE	DO
SET		[MedicalCoverageCode]	=	PDCC.[eeCoverageLevelsID],
		[ProductBAFFCode1] 		= 	PROD.[EmployerKey],
		[MedicalCarrierID] 		= 	OPT.[EmployerKey],
		[OptionBAFFCode1] 		= 	OPT.[EmployerKey],
		[MedicalStartDate] 		= 	PC.[CoverageBeginDate],
		[MedicalEndDate] 		= 	PDCC.[CoverageEndDate],
		[TableRecordIDMed] 		= 	PDCC.[TableRecordID]
FROM	DataOutMPGC04COBRAParticipants DO
		INNER JOIN Persons50 P
			ON 	P.[mapJobsID] 			= 	DO.[mapJobsID]
			AND	P.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN Dependents50 D
			ON	D.[mapJobsID]			=	P.[mapJobsID]
			AND	D.[PersonsID]			=	P.[PersonsID]
		INNER JOIN PersonDependentCobraCoverage45 PDCC
			ON	PDCC.[mapJobsID]		=	DO.[mapJobsID]
			AND PDCC.[PersonsID]		=	DO.[PersonsID]
			AND	PDCC.[DependentsID]		=	DO.[DependentsID]
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID]			=	PDCC.[mapJobsID]
			AND	PC.[PersonsID]			=	PDCC.[PersonsID]
			AND PC.[ProductsID]			=	PDCC.[ProductsID]
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID]		=	PDCC.[EmployersID]
			AND	PROD.[ProductsID] 		= 	PDCC.[ProductsID]
			AND	PROD.[EmployerKey]		=	'1'
		INNER JOIN camOptions AS OPT
			ON 	OPT.[EmployersID]		=	PDCC.[EmployersID]
			AND	OPT.[ProductsID] 		=	PDCC.[ProductsID]
			AND OPT.[OptionsID] 		= 	PDCC.[OptionsID]
			AND	OPT.[EmployerKey]		!=	'99'
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
	Dental Coverage -- Employees
*************************************************************************/
SET @varLogMsg = 'Update Fields for Dental Coverage - Employees'
		
UPDATE	DO
SET		[DentalCoverageCode]	=	PDCC.[eeCoverageLevelsID],
		[ProductBAFFCode2] 		= 	PROD.[EmployerKey],
		[DentalCarrierID] 		= 	OPT.[EmployerKey],
		[OptionBAFFCode2] 		= 	OPT.[EmployerKey],
		[TableRecordIDDent] 	= 	PDCC.[TableRecordID]
FROM	DataOutMPGC04COBRAParticipants DO
		INNER JOIN Persons50 P
			ON 	P.[mapJobsID] 			= 	DO.[mapJobsID]
			AND	P.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN PersonDependentCobraCoverage45 PDCC
			ON	PDCC.[mapJobsID]		=	DO.[mapJobsID]
			AND PDCC.[PersonsID]		=	DO.[PersonsID]
			AND	PDCC.[DependentsID]		IS NULL
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID]			=	PDCC.[mapJobsID]
			AND	PC.[PersonsID]			=	PDCC.[PersonsID]
			AND PC.[ProductsID]			=	PDCC.[ProductsID]
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID]		=	PDCC.[EmployersID]
			AND	PROD.[ProductsID] 		= 	PDCC.[ProductsID]
			AND	PROD.[EmployerKey]		=	'2'
		INNER JOIN camOptions AS OPT
			ON 	OPT.[EmployersID]		=	PDCC.[EmployersID]
			AND	OPT.[ProductsID] 		=	PDCC.[ProductsID]
			AND OPT.[OptionsID] 		= 	PDCC.[OptionsID]
			AND	OPT.[EmployerKey]		!=	'99'
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
	Dental Coverage  -- Dependents
*************************************************************************/
SET @varLogMsg = 'Update Fields for Dental Coverage - Dependents'
		
UPDATE	DO
SET		[DentalCoverageCode]	=	PDCC.[eeCoverageLevelsID],
		[ProductBAFFCode2] 		= 	PROD.[EmployerKey],
		[DentalCarrierID] 		= 	OPT.[EmployerKey],
		[OptionBAFFCode2] 		= 	OPT.[EmployerKey],
		[TableRecordIDDent] 	= 	PDCC.[TableRecordID]
FROM	DataOutMPGC04COBRAParticipants DO
		INNER JOIN Persons50 P
			ON 	P.[mapJobsID] 			= 	DO.[mapJobsID]
			AND	P.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN Dependents50 D
			ON	D.[mapJobsID]			=	P.[mapJobsID]
			AND	D.[PersonsID]			=	P.[PersonsID]
		INNER JOIN PersonDependentCobraCoverage45 PDCC
			ON	PDCC.[mapJobsID]		=	DO.[mapJobsID]
			AND PDCC.[PersonsID]		=	DO.[PersonsID]
			AND	PDCC.[DependentsID]		=	DO.[DependentsID]
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID]			=	PDCC.[mapJobsID]
			AND	PC.[PersonsID]			=	PDCC.[PersonsID]
			AND PC.[ProductsID]			=	PDCC.[ProductsID]
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID]		=	PDCC.[EmployersID]
			AND	PROD.[ProductsID] 		= 	PDCC.[ProductsID]
			AND	PROD.[EmployerKey]		=	'2'
		INNER JOIN camOptions AS OPT
			ON 	OPT.[EmployersID]		=	PDCC.[EmployersID]
			AND	OPT.[ProductsID] 		=	PDCC.[ProductsID]
			AND OPT.[OptionsID] 		= 	PDCC.[OptionsID]
			AND	OPT.[EmployerKey]		!=	'99'
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
	Vision Coverage - Employees
*************************************************************************/
SET @varLogMsg = 'Update Fields for Vision Coverage - Employees'
		
UPDATE	DO
SET		[VisionCoverageCode]	=	PDCC.[eeCoverageLevelsID],
		[ProductBAFFCode3] 		= 	PROD.[EmployerKey],
		[VisionCarrierID] 		= 	OPT.[EmployerKey],
		[OptionBAFFCode3] 		= 	OPT.[EmployerKey],
		[TableRecordIDVis] 		= 	PDCC.[TableRecordID]
FROM	DataOutMPGC04COBRAParticipants DO
		INNER JOIN Persons50 P
			ON 	P.[mapJobsID] 			= 	DO.[mapJobsID]
			AND	P.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN PersonDependentCobraCoverage45 PDCC
			ON	PDCC.[mapJobsID]		=	DO.[mapJobsID]
			AND PDCC.[PersonsID]		=	DO.[PersonsID]
			AND	PDCC.[DependentsID]		IS NULL
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID]			=	PDCC.[mapJobsID]
			AND	PC.[PersonsID]			=	PDCC.[PersonsID]
			AND PC.[ProductsID]			=	PDCC.[ProductsID]
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID]		=	PDCC.[EmployersID]
			AND	PROD.[ProductsID] 		= 	PDCC.[ProductsID]
			AND	PROD.[EmployerKey]		=	'3'
		INNER JOIN camOptions AS OPT
			ON 	OPT.[EmployersID]		=	PDCC.[EmployersID]
			AND	OPT.[ProductsID] 		=	PDCC.[ProductsID]
			AND OPT.[OptionsID] 		= 	PDCC.[OptionsID]
			AND	OPT.[EmployerKey]		!=	'99'
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
	Vision Coverage - Dependents
*************************************************************************/
SET @varLogMsg = 'Update Fields for Vision Coverage - Dependents'
		
UPDATE	DO
SET		[VisionCoverageCode]	=	PDCC.[eeCoverageLevelsID],
		[ProductBAFFCode3] 		= 	PROD.[EmployerKey],
		[VisionCarrierID] 		= 	OPT.[EmployerKey],
		[OptionBAFFCode3] 		= 	OPT.[EmployerKey],
		[TableRecordIDVis] 		= 	PDCC.[TableRecordID]
FROM	DataOutMPGC04COBRAParticipants DO
		INNER JOIN Persons50 P
			ON 	P.[mapJobsID] 			= 	DO.[mapJobsID]
			AND	P.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN Dependents50 D
			ON	D.[mapJobsID]			=	P.[mapJobsID]
			AND	D.[PersonsID]			=	P.[PersonsID]
		INNER JOIN PersonDependentCobraCoverage45 PDCC
			ON	PDCC.[mapJobsID]		=	DO.[mapJobsID]
			AND PDCC.[PersonsID]		=	DO.[PersonsID]
			AND	PDCC.[DependentsID]		=	DO.[DependentsID]
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID]			=	PDCC.[mapJobsID]
			AND	PC.[PersonsID]			=	PDCC.[PersonsID]
			AND PC.[ProductsID]			=	PDCC.[ProductsID]
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID]		=	PDCC.[EmployersID]
			AND	PROD.[ProductsID] 		= 	PDCC.[ProductsID]
			AND	PROD.[EmployerKey]		=	'3'
		INNER JOIN camOptions AS OPT
			ON 	OPT.[EmployersID]		=	PDCC.[EmployersID]
			AND	OPT.[ProductsID] 		=	PDCC.[ProductsID]
			AND OPT.[OptionsID] 		= 	PDCC.[OptionsID]
			AND	OPT.[EmployerKey]		!=	'99'
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
	FSA Coverage
*************************************************************************/
SET @varLogMsg = 'Update Fields for FSA Coverage'
/*		
UPDATE	DO
SET		[MedicalFSAAmount]		=	PC.[MonthlyCostPre],
		[ProductBAFFCode19] 	= 	PROD.[EmployerKey],
		[OptionBAFFCode19] 		= 	OPT.[EmployerKey],
		[TableRecordIDFSA] 		= 	PDCC.[TableRecordID]
FROM	DataOutMPGC04COBRAParticipants DO
		INNER JOIN Persons50 P
			ON 	P.[mapJobsID] 			= 	DO.[mapJobsID]
			AND	P.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN PersonDependentCobraCoverage45 PDCC
			ON	PDCC.[mapJobsID]		=	DO.[mapJobsID]
			AND PDCC.[PersonsID]		=	DO.[PersonsID]
			AND	PDCC.[DependentsID]		IS NULL
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID]			=	PDCC.[mapJobsID]
			AND	PC.[PersonsID]			=	PDCC.[PersonsID]
			AND PC.[ProductsID]			=	PDCC.[ProductsID]
		INNER JOIN camProducts AS PROD
			ON	PROD.[ProductsID] 		= 	PDCC.[ProductsID]
			AND	PROD.[EmployerKey]		=	'19'
		INNER JOIN camOptions AS OPT
			ON	OPT.[ProductsID] 		=	PDCC.[ProductsID]
			AND OPT.[OptionsID] 		= 	PDCC.[OptionsID]
			AND	OPT.[EmployerKey]		!=	'99'
WHERE	DO.[mapJobsID] = @intJobsID
*/

UPDATE	DO
SET		[MedicalFSAAmount]		=	PC.[MonthlyCostPre],
		[ProductBAFFCode19] 	= 	PROD.[EmployerKey],
		[OptionBAFFCode19] 		= 	OPT.[EmployerKey],
		[TableRecordIDFSA] 		= 	DO.[TableRecordIDMed]
FROM	DataOutMPGC04COBRAParticipants DO
		INNER JOIN PersonCoverage50 PC
			ON	PC.[mapJobsID]			=	DO.[mapJobsID]
			AND	PC.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON	PROD.[ProductsID] 		= 	PC.[ProductsID]
			AND	PROD.[EmployerKey]		=	'19'
		INNER JOIN camOptions AS OPT
			ON	OPT.[ProductsID] 		=	PC.[ProductsID]
			AND OPT.[OptionsID] 		= 	PC.[OptionsID]
			AND	OPT.[EmployerKey]		!=	'99'
WHERE	DO.[mapJobsID] = @intJobsID

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*******************************************************************************************************
	
	
		REMOVE DEPENDENTS FROM Participants File SECTION
	
	
********************************************************************************************************/


/*************************************************************************
	Remove Children medical records from Dependent events  if Spouse has COBRA
*************************************************************************/
SET @varLogMsg = 'Remove Children medical records from Dependent events if Spouse has COBRA'

UPDATE	DOChild	
SET		[MedicalCarrierID]		=	NULL,
		[MedicalCoverageCode]	=	NULL,
		[TableRecordIDMed]		=	NULL
FROM	DataOutMPGC04COBRAParticipants DOChild
		INNER JOIN DataOutMPGC04COBRAParticipants DOSpouse
			ON 	DOSpouse.[mapJobsID] 			= 	DOChild.[mapJobsID]
			AND	DOSpouse.[PersonsID]			=	DOChild.[PersonsID]
			AND	DOSpouse.[IsSubscriber]			=	DOChild.[IsSubscriber]
			AND	DOSpouse.[ProductBAFFCode1]		=	DOChild.[ProductBAFFCode1]
			AND	DOSpouse.[OptionBAFFCode1]		=	DOChild.[OptionBAFFCode1]
			AND	DOSpouse.[eeDependentRelationID] in (2,8)
			AND	DOChild.[eeDependentRelationID] not in (2,8)
WHERE	DOSpouse.[mapJobsID] = @intJobsID
AND		DOSpouse.[IsSubscriber] = 0
AND		DOSpouse.[eeEventsID] in (11,16)
AND		DOSpouse.[ProductBAFFCode1] IS NOT NULL
AND		DOChild.[ProductBAFFCode1] IS NOT NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		 


/*************************************************************************
	Remove Children Dental records from Dependent events if Spouse has COBRA
*************************************************************************/
SET @varLogMsg = 'Remove Children Dental records from Dependent events if Spouse has COBRA'

UPDATE	DOChild
SET		[DentalCarrierID]		=	NULL,
		[DentalCoverageCode]	=	NULL,
		[TableRecordIDDent]		=	NULL
FROM	DataOutMPGC04COBRAParticipants DOChild
		INNER JOIN DataOutMPGC04COBRAParticipants DOSpouse
			ON 	DOSpouse.[mapJobsID] 			= 	DOChild.[mapJobsID]
			AND	DOSpouse.[PersonsID]			=	DOChild.[PersonsID]
			AND	DOSpouse.[IsSubscriber]			=	DOChild.[IsSubscriber]
			AND	DOSpouse.[ProductBAFFCode2]		=	DOChild.[ProductBAFFCode2]
			AND	DOSpouse.[OptionBAFFCode2]		=	DOChild.[OptionBAFFCode2]
			AND	DOSpouse.[eeDependentRelationID] in (2,8)
			AND	DOChild.[eeDependentRelationID] not in (2,8)
WHERE	DOSpouse.[mapJobsID] = @intJobsID
AND		DOSpouse.[IsSubscriber] = 0
AND		DOSpouse.[eeEventsID] in (11,16)
AND		DOSpouse.[ProductBAFFCode2] IS NOT NULL
AND		DOChild.[ProductBAFFCode2] IS NOT NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		 


/*************************************************************************
	Remove Children Vision records from Dependent events if Spouse has COBRA
*************************************************************************/
SET @varLogMsg = 'Remove Children Vision records from Dependent events if Spouse has COBRA'

UPDATE	DOChild
SET		[VisionCarrierID]		=	NULL,
		[VisionCoverageCode]	=	NULL,
		[TableRecordIDVis]		=	NULL
FROM	DataOutMPGC04COBRAParticipants DOChild
		INNER JOIN DataOutMPGC04COBRAParticipants DOSpouse
			ON 	DOSpouse.[mapJobsID] 			= 	DOChild.[mapJobsID]
			AND	DOSpouse.[PersonsID]			=	DOChild.[PersonsID]
			AND	DOSpouse.[IsSubscriber]			=	DOChild.[IsSubscriber]
			AND	DOSpouse.[ProductBAFFCode3]		=	DOChild.[ProductBAFFCode3]
			AND	DOSpouse.[OptionBAFFCode3]		=	DOChild.[OptionBAFFCode3]
			AND	DOSpouse.[eeDependentRelationID] in (2,8)
			AND	DOChild.[eeDependentRelationID] not in (2,8)
WHERE	DOSpouse.[mapJobsID] = @intJobsID
AND		DOSpouse.[IsSubscriber] = 0
AND		DOSpouse.[eeEventsID] in (11,16)
AND		DOSpouse.[ProductBAFFCode3] IS NOT NULL
AND		DOChild.[ProductBAFFCode3] IS NOT NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		 


/*************************************************************************
	Remove Children FSA records from Dependent events if Spouse has COBRA
*************************************************************************/
SET @varLogMsg = 'Remove Children FSA records from Dependent events if Spouse has COBRA'

UPDATE	DOChild
SET		[MedicalFSACarrierID]	=	NULL,
		[MedicalFSAAmount]		=	NULL,
		[TableRecordIDFSA]		=	NULL
FROM	DataOutMPGC04COBRAParticipants DOChild
		INNER JOIN DataOutMPGC04COBRAParticipants DOSpouse
			ON 	DOSpouse.[mapJobsID] 			= 	DOChild.[mapJobsID]
			AND	DOSpouse.[PersonsID]			=	DOChild.[PersonsID]
			AND	DOSpouse.[IsSubscriber]			=	DOChild.[IsSubscriber]
			AND	DOSpouse.[ProductBAFFCode19]	=	DOChild.[ProductBAFFCode19]
			AND	DOSpouse.[OptionBAFFCode19]		=	DOChild.[OptionBAFFCode19]
			AND	DOSpouse.[eeDependentRelationID] in (2,8)
			AND	DOChild.[eeDependentRelationID] not in (2,8)
WHERE	DOSpouse.[mapJobsID] = @intJobsID
AND		DOSpouse.[IsSubscriber] = 0
AND		DOSpouse.[eeEventsID] in (11,16)
AND		DOSpouse.[ProductBAFFCode19] IS NOT NULL
AND		DOChild.[ProductBAFFCode19] IS NOT NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		 

/*************************************************************************
	Error records with no TableRecordIDs
*************************************************************************/
SET @varLogMsg = 'Error records with no TableRecordIDs'

UPDATE	DOChild
SET		[ErrorFlag]		= '1'
FROM	DataOutMPGC04COBRAParticipants DOChild
WHERE	DOChild.[mapJobsID] 		= @intJobsID
AND		DOChild.[TableRecordIDMed] 	IS NULL
AND		DOChild.[TableRecordIDDent] IS NULL
AND		DOChild.[TableRecordIDVis] 	IS NULL
AND		DOChild.[TableRecordIDFSA] 	IS NULL
AND		DOChild.[TableRecordIDEAP]	IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		 



/*************************************************************************
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions'

EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID



								
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
BUSINESS RULE
*************************************************************************/
SET @varLogMsg = 'Business Rules'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMPGC04COBRAParticipants', 'DateofBirth', 		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMPGC04COBRAParticipants', 'QualificationDate',101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMPGC04COBRAParticipants', 'HireDate', 		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMPGC04COBRAParticipants', 'MedicalStartDate', 		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutMPGC04COBRAParticipants', 'MedicalEndDate', 		101

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/***********************************************************
		UPDATE THE CAMPUS with People that have been sent to COBRA
		Do Not Update the Campus if We are in TEST MODE
***********************************************************/

/**********************************************************************************************	
		Update COBRA Flags in Campus by Population of mapExecuteStatements table
		if we are not running in TEST mode
**********************************************************************************************/
IF(@intTestMode = 0)
	BEGIN
		SET @varLogMsg = 'Set COBRA Flags Logic'
	
		EXEC sp_br_UpdateCOBRAFlags	@intEmployersID,
									@intJobsID,
									@varDOTableName 				= 'DataOutMPGC04COBRAParticipants',
									@intCOBRAProducts 				= 5, -- # of COBRA Products
									@varAryCOBRARecordIDFieldNames 	= 'TableRecordIDMed,TableRecordIDDent,TableRecordIDVis,TableRecordIDFSA,TableRecordIDEAP',
									@varErrorFlagFieldName 			= 'ErrorFlag'
	


		
		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END
	

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
		
	END
	
	
/*************************************************************************
	 HEADER / TRAILER
*************************************************************************/
/*
SET @varLogMsg = 'HEADER / TRAILER'	



IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

*/


RETURN


ERRORHANDLER:
	--Get the SP name
	SELECT	@varSPName = object_name(@@procid)

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Error at ' + @varLogMsg
			ELSE 'General Error at #' + Cast(@intError as varchar)
			
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0, 0
	
	RAISERROR(@varMessage, 16, 1)

	RETURN



go
dba.stagetodbo
go
