CREATE PROCEDURE [dbo].[sp_dp_Interface_Activision_C07_ADP_COBRA]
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
Purpose :	This Proc will pull COBRA information for Activision to ADP
Inputs  :   EmployersID
			JobID
		
Returns :   None
Authors	:	Thuy Bui				11/01/2005
History:	Thuy Bui				11/01/2005		Created
			Richard W Collins		03/17/2006		Modified
			Converted to DP
Notes:		
Sample:
	DECLARE @intEmployersID 		int
	DECLARE @intJobsID				int
	DECLARE @intTestMode 			int
    DECLARE @intLogLoadID 			int
	
	SET 	@intEmployersID 	= xx
	SET 	@intJobsID 			= xxx
	SET 	@intTestMode 		= 1
	SET 	@intLogLoadID 		= -1
exec 	dbo.sp_dp_Interface_Activision_C07_ADP_COBRA 	@intEmployersID, @intJobsID
*******************************************************************/
DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE	@intTableRecordIDMed	int
DECLARE	@intTableRecordIDDent	int
DECLARE	@intTableRecordIDFSA	int
DECLARE	@intTableRecordIDOth	int
DECLARE	@intTableRecordIDVis	int
DECLARE	@intTableRecordIDEAP	int
DECLARE @varSQL					varchar(8000)
/*
	DECLARE @intEmployersID 		int
	DECLARE @intJobsID				int
	DECLARE @intTestMode 			int
	DECLARE @intLogLoadID 			int
	
	SET 	@intEmployersID 	= xx
	SET 	@intJobsID 			= xxx
	SET 	@intTestMode 		= 1
	SET 	@intLogLoadID 		= -1
	
	
*/
SET NOCOUNT ON
/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
exec sp_DATAOUT_Activision_C07_ADP_COBRA	@intEmployersID, 
											@intJobsID,
											@intLogLoadID
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 7
		GOTO 	ERRORHANDLER
	END
/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END
/*************************************************************************
BUSINESS RULE
*************************************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC07ADPCOBRABen', 	'DateofBirth', 				112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC07ADPCOBRABen', 	'COBRAQualifyingEventDate', 112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC07ADPCOBRADep', 	'DateofBirth', 				112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC07ADPCOBRAPart', 	'HIPAAWaitPeriodStartDate', 112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC07ADPCOBRAPart', 	'HIPAACoverageStartDate', 	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC07ADPCOBRAPart', 	'HIPAACoverageEndDate',		112
/**********************************************************************************************	
		Update COBRA Flags in Campus by Population of mapExecuteStatements table
		if we are not running in TEST mode
**********************************************************************************************/
IF(@intTestMode = 0)
	BEGIN
		EXEC sp_br_UpdateCOBRAFlags	@intEmployersID,
									@intJobsID,
									@varDOTableName 				= 'DataOutActivisionC07ADPCOBRAPart',
									@intCOBRAProducts 				= 5,
									@varAryCOBRARecordIDFieldNames 	= 'TableRecordIDMed,TableRecordIDDent,TableRecordIDVis,TableRecordIDFSA,TableRecordIDEAP',
									@varErrorFlagFieldName 			= 'ErrorFlag'
	END
	
/*************************************************************************
HEADER / TRAILER
DataOutActivisionC07ADPCOBRAHeader.FileNumber 
	begins w/ "001" and increment by 2 each time we send a file
*************************************************************************/
-- Get previsous header's FileNumber value
DECLARE @vcFileNumber	varchar(3)
SELECT	@vcFileNumber = [FileNumber]
FROM	DataOutActivisionC07ADPCOBRAHeader
WHERE	[mapJobsID] = @intJobsID
IF @vcFileNumber IS NULL
	SET @vcFileNumber = '001'
ELSE
	SET @vcFileNumber = CAST((CAST(@vcFileNumber AS int) + 2) AS varchar(3))
-- Clean out old data
DELETE
FROM	DataOutActivisionC07ADPCOBRAHeader
WHERE	[mapJobsID] = @intJobsID
/************************************************************
		Insert the Data into  -- DataOutActivisionC07ADPCOBRAHeader --
************************************************************/
INSERT	INTO DataOutActivisionC07ADPCOBRAHeader
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[RecordType],
		[EmployerID],
		[FileNumber],
		[FileCreationDate],
		[EDTVersion],
		[Filler],
		[Terminator],
		[AdditionalInformation],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				'H',                                                   -- [RecordType]
				'21710',                                                   -- [EmployerID]
				@vcFileNumber,                                                   -- [FileNumber]
				GETDATE(),                                             -- [FileCreationDate]
				'4.1',                                                   -- [EDTVersion]
				NULL,                                                       -- [Filler]
				'X',                                                   -- [Terminator]
				NULL,                                        -- [AdditionalInformation]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		)
--Purge the data for the load
DELETE
FROM	DataOutActivisionC07ADPCOBRATrailer
WHERE	mapJobsID = @intJobsID
/************************************************************
		Insert the Data into  -- DataOutActivisionC07ADPCOBRATrailer --
************************************************************/
DECLARE	@iRowCount	int
DECLARE	@iBenCount	int
DECLARE	@iDepCount	int
DECLARE	@iCovCount	int
DECLARE	@iParCount	int
SELECT	@iBenCount = COUNT(*)
FROM	DataOutActivisionC07ADPCOBRABen
WHERE	[mapJobsID] = @intJobsID
SELECT	@iDepCount = COUNT(*)
FROM	DataOutActivisionC07ADPCOBRADep
WHERE	[mapJobsID] = @intJobsID
SELECT	@iCovCount = COUNT(*)
FROM	DataOutActivisionC07ADPCOBRACov
WHERE	[mapJobsID] = @intJobsID
SELECT	@iParCount = COUNT(*)
FROM	DataOutActivisionC07ADPCOBRAPart
WHERE	[mapJobsID] = @intJobsID
SET		@iRowCount = @iBenCount + @iDepCount + @iCovCount + @iParCount
INSERT	INTO DataOutActivisionC07ADPCOBRATrailer
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[RecordType],
		[EmployerID],
		[RowCount],
		[BeneficiaryRecordCount],
		[DependentRecordCount],
		[CoverageRecordCount],
		[ParticipantRecordCount],
		[Filler],
		[Terminator],
		[AdditionalInformation],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intLogLoadID,                                             -- [mapFileLoadLogID]
				'T',                                                   -- [RecordType]
				'21710',                                                   -- [EmployerID]
				CAST(@iRowCount AS varchar),                                                     -- [RowCount]
				CAST(@iBenCount AS varchar),                                       -- [BeneficiaryRecordCount]
				CAST(@iDepCount AS varchar),                                         -- [DependentRecordCount]
				CAST(@iCovCount AS varchar),                                          -- [CoverageRecordCount]
				CAST(@iParCount AS varchar),                                       -- [ParticipantRecordCount]
				NULL,                                                       -- [Filler]
				'X',                                                   -- [Terminator]
				NULL,                                        -- [AdditionalInformation]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]
		)
/*************************************************************************
BUSINESS RULES
*************************************************************************/
--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, 
					@intJobsID
RETURN
ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)


	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem with sp_get_Job_Prefs.'
			WHEN 2 THEN 'Error There was a Problem with sp_LogLoad_NoSelect.'
			WHEN 3 THEN 'Error There was a Problem with sp_br_DeleteTablesForJob.'
			WHEN 4 THEN 'Error There was a Problem with sp_Util_AddLinkedServer_WithReturn'
			WHEN 5 THEN 'Error There was a Problem with sp_get_BAFF_CampusConfigTables.'
			WHEN 6 THEN 'Error There was a Problem with sp_get_BAFF_Standard_Tables.'
			WHEN 7 THEN 'Error There was a Problem with sp_DATAOUT_Activision_C07_ADP_COBRA.'
			WHEN 8 THEN 'Error There was a Problem with sp_Conversion_ForJobTables.'
		END
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)
	RETURN

go
dba.stagetodbo
go
