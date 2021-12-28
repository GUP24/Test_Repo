CREATE PROCEDURE stage.sp_JobLogic_ICW_C06_COBRA_Pro
	(
		@intEmployersID  	as int,   
		@intJobsID    		as int,  
		@intLogLoadID  		as int,  
		@intTestMode  		as int,  
		@intAuditMode  		as int,  
		@intTrackChanges  	as int  
	)

AS

/******************************************************************
Purpose :	This Proc will run Job specific logic for the COBRA data feed from **Employer** to **Carrier**

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Thuy Bui			06/30/2006

History:	Richard W Collins	01/12/2007	Modified Per TD #1928 and ITG #46912
			New DataOut for 2007 Plan Year

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 25
SET		@intJobsID 			= 819
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0

EXEC 	[dbo].[sp_JobLogic_ICW_C06_COBRA_Pro] 	@intEmployersID, 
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

	SET 	@intEmployersID		= 25
	SET		@intJobsID 			= 819
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/

SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_ICW_C06_COBRA_Pro'

/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'DataOut Stored Procedure'

exec sp_DATAOUT_ICW_C06_COBRA_2007		@intEmployersID, 
										@intJobsID,
										@intLogLoadID

						
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions'

-- TNB 20040908 CODECHANGE
UPDATE	DOE
SET		[CoverageLevel1] = 
			CASE
				WHEN [QualifyingEventCode] IN ('11', '12', '16') THEN
					CASE
						WHEN [CoverageLevel1] = '9' 	THEN 'CHO'
						WHEN [CoverageLevel1] = '3' 	THEN 'SPO'
						WHEN [CoverageLevel1] = '43' 	THEN 'SPO'
						WHEN [CoverageLevel1] = '12' 	THEN 'LPO'
						WHEN [CoverageLevel1] = '48' 	THEN 'LPO'
						WHEN [CoverageLevel1] IN ('42', '49') 	THEN
							CASE	(
										SELECT	SUM(CAST(DOD.[Relationship] AS int))
										FROM	DataOutICWC06CobraSubscriber AS DOD
										WHERE	DOD.[mapJobsID] = @intJobsID
										AND		DOD.[TableRecordType] = 'D'
										AND		DOD.[PersonsMapperID] = DOE.[PersonsMapperID]
									) 
								WHEN 1 THEN 'SPO'
								WHEN 3 THEN 'SPC'
								WHEN 5 THEN 'LPO'
								ELSE 'LPC'
							END
						ELSE [CoverageLevel1]
					END
				ELSE [CoverageLevel1]
			END
FROM	DataOutICWC06CobraSubscriber AS DOE
WHERE	DOE.[mapJobsID] = @intJobsID
AND		DOE.[TableRecordType] = 'E'


UPDATE	DOE
SET		[CoverageLevel1A] = 
			CASE
				WHEN [QualifyingEventCode] IN ('11', '12', '16') THEN
					CASE
						WHEN [CoverageLevel1A] = '9' 	THEN 'CHO'
						WHEN [CoverageLevel1A] = '3' 	THEN 'SPO'
						WHEN [CoverageLevel1A] = '43' 	THEN 'SPO'
						WHEN [CoverageLevel1A] = '12' 	THEN 'LPO'
						WHEN [CoverageLevel1A] = '48' 	THEN 'LPO'
						WHEN [CoverageLevel1A] IN ('42', '49') 	THEN
							CASE	(
										SELECT	SUM(CAST(DOD.[Relationship] AS int))
										FROM	DataOutICWC06CobraSubscriber AS DOD
										WHERE	DOD.[mapJobsID] = @intJobsID
										AND		DOD.[TableRecordType] = 'D'
										AND		DOD.[PersonsMapperID] = DOE.[PersonsMapperID]
									) 
								WHEN 1 THEN 'SPO'
								WHEN 3 THEN 'SPC'
								WHEN 5 THEN 'LPO'
								ELSE 'LPC'
							END
						ELSE [CoverageLevel1A]
					END
				ELSE [CoverageLevel1A]
			END
FROM	DataOutICWC06CobraSubscriber AS DOE
WHERE	DOE.[mapJobsID] = @intJobsID
AND		DOE.[TableRecordType] = 'E'


UPDATE	DOE
SET		[CoverageLevel1V] = 
			CASE
				WHEN [QualifyingEventCode] IN ('11', '12', '16') THEN
					CASE
						WHEN [CoverageLevel1V] = '9' 	THEN 'CHO'
						WHEN [CoverageLevel1V] = '3' 	THEN 'SPO'
						WHEN [CoverageLevel1V] = '43' 	THEN 'SPO'
						WHEN [CoverageLevel1V] = '12' 	THEN 'LPO'
						WHEN [CoverageLevel1V] = '48' 	THEN 'LPO'
						WHEN [CoverageLevel1V] IN ('42', '49') 	THEN
							CASE	(
										SELECT	SUM(CAST(DOD.[Relationship] AS int))
										FROM	DataOutICWC06CobraSubscriber AS DOD
										WHERE	DOD.[mapJobsID] = @intJobsID
										AND		DOD.[TableRecordType] = 'D'
										AND		DOD.[PersonsMapperID] = DOE.[PersonsMapperID]
									) 
								WHEN 1 THEN 'SPO'
								WHEN 3 THEN 'SPC'
								WHEN 5 THEN 'LPO'
								ELSE 'LPC'
							END
						ELSE [CoverageLevel1V]
					END
				ELSE [CoverageLevel1V]
			END
FROM	DataOutICWC06CobraSubscriber AS DOE
WHERE	DOE.[mapJobsID] = @intJobsID
AND		DOE.[TableRecordType] = 'E'


UPDATE	DOE
SET		[CoverageLevel2] = 
			CASE
				WHEN [QualifyingEventCode] IN ('11', '12', '16') THEN
					CASE
						WHEN [CoverageLevel2] = '9' 	THEN 'CHO'
						WHEN [CoverageLevel2] = '3' 	THEN 'SPO'
						WHEN [CoverageLevel2] = '43' 	THEN 'SPO'
						WHEN [CoverageLevel2] = '12' 	THEN 'LPO'
						WHEN [CoverageLevel2] = '48' 	THEN 'LPO'
						WHEN [CoverageLevel2] IN ('42', '49') 	THEN
							CASE	(
										SELECT	SUM(CAST(DOD.[Relationship] AS int))
										FROM	DataOutICWC06CobraSubscriber AS DOD
										WHERE	DOD.[mapJobsID] = @intJobsID
										AND		DOD.[TableRecordType] = 'D'
										AND		DOD.[PersonsMapperID] = DOE.[PersonsMapperID]
									) 
								WHEN 1 THEN 'SPO'
								WHEN 3 THEN 'SPC'
								WHEN 5 THEN 'LPO'
								ELSE 'LPC'
							END
						ELSE [CoverageLevel2]
					END
				ELSE [CoverageLevel2]
			END
FROM	DataOutICWC06CobraSubscriber AS DOE
WHERE	DOE.[mapJobsID] = @intJobsID
AND		DOE.[TableRecordType] = 'E'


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

EXEC sp_br_Chop_Field		 	@intEmployersId, @intJobsId, 'DataOutICWC06CobraSubscriber', 'MiddleInitial', 1
EXEC sp_br_SSN_To_AllNumeric	@intEmployersId, @intJobsId, 'DataOutICWC06CobraSubscriber', 'EmployeeSSN'
EXEC sp_br_SSN_To_AllNumeric	@intEmployersId, @intJobsId, 'DataOutICWC06CobraSubscriber', 'DependentSSN'
EXEC sp_br_ReplaceField_For_Job					 @intJobsId, 'DataOutICWC06CobraSubscriber', 'Zip', 			'-', ''
EXEC sp_br_ReplaceField_For_Job					 @intJobsId, 'DataOutICWC06CobraSubscriber', 'EmployeeSSN', 	'-', ''
EXEC sp_br_ReplaceField_For_Job					 @intJobsId, 'DataOutICWC06CobraSubscriber', 'DependentSSN',	'-', ''

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC06CobraSubscriber', 'DateOfBirth', 				999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC06CobraSubscriber', 'WaitingPeriodStartDate',		999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC06CobraSubscriber', 'MedicalCoverageStartDate',	999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC06CobraSubscriber', 'QualifyingEventDate',			999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC06CobraSubscriber', 'TransmitDate',				999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC06CobraSubscriber', 'PreCOBRACoverageEndDate1',	999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC06CobraSubscriber', 'PreCOBRACoverageEndDate1V',	999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC06CobraSubscriber', 'PreCOBRACoverageEndDate1A',	999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC06CobraSubscriber', 'PreCOBRACoverageEndDate2',	999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC06CobraSubscriber', 'PreCOBRACoverageEndDate19',	999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC06CobraSubscriber', 'PreCOBRACoverageEndDate20',	999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutICWC06CobraSubscriber', 'PreCOBRACoverageEndDate55',	999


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
/***********************************************************
		Err record that already sent before
***********************************************************/
UPDATE 	DOP
SET 	[ErrorFlag] = 1
FROM	DataOutICWC06CobraSubscriber AS DOP
		INNER JOIN ArchiveDataOutICWC06CobraSubscriber AS ADOP 
			ON 	ADOP.[mapJobsID] 						= 	DOP.[mapJobsID]
			AND ADOP.[MapperID] 						= 	DOP.[MapperID]
			AND	ISNULL(ADOP.[QualifyingEventDate], '')	=	ISNULL(DOP.[QualifyingEventDate], '')
			AND	ISNULL(ADOP.[PlanID1], '')				=	ISNULL(DOP.[PlanID1], '')
			AND	ISNULL(ADOP.[PlanID1V], '')				=	ISNULL(DOP.[PlanID1V], '')
			AND	ISNULL(ADOP.[PlanID1A], '')				=	ISNULL(DOP.[PlanID1A], '')
			AND	ISNULL(ADOP.[PlanID2], '')				=	ISNULL(DOP.[PlanID2], '')
			AND	ISNULL(ADOP.[PlanID19], '')				=	ISNULL(DOP.[PlanID19], '')
			AND	ISNULL(ADOP.[PlanID20], '')				=	ISNULL(DOP.[PlanID20], '')
			AND	ISNULL(ADOP.[PlanID55], '')				=	ISNULL(DOP.[PlanID55], '')
WHERE 	DOP.[mapJobsID] = @intJobsID
AND		(
			DOP.[ErrorFlag] IS NULL OR	
			DOP.[ErrorFlag] <= 0
		)


/**********************************************************************************************	
		Update COBRA Flags in Campus by Population of mapExecuteStatements table
		if we are not running in TEST mode
**********************************************************************************************/
IF(@intTestMode = 0)
	BEGIN
		SET @varLogMsg = 'Set COBRA Flags Logic'
	
		EXEC sp_br_UpdateCOBRAFlags	@intEmployersID,
									@intJobsID,
									@varDOTableName 				= 'DataOutICWC06CobraSubscriber',
									@intCOBRAProducts 				= 5, -- # of COBRA Products
									@varAryCOBRARecordIDFieldNames 	= 'TableRecordID1, TableRecordID2, TableRecordID19, TableRecordID20, TableRecordID55',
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





RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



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
