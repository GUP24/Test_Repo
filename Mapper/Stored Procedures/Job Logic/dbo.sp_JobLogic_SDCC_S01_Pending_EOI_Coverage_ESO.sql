CREATE PROCEDURE stage.sp_JobLogic_SDCC_S01_Pending_EOI_Coverage_ESO
	(  
		@intEmployersID  	as int,   
		@intJobsID    		as int,  
		@intLogLoadID  		as int,  
		@intTestMode  		as int,  
		@intAuditMode  		as int,  
		@intTrackChanges	as int  
	)  

AS

/******************************************************************
Purpose :	This Proc will run Job specific logic for the Proprietary data 
			feed from Campus to ESI for SDCC Pending EOI Coverages

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		08/07/2007		Per TD #2284

History:	Gopala					03/28/2008		Per TD #2917
									Added logic to update EERequestedLifeVolume from Prod 8 OR 14
									depending on the ClassID. These products are mutually exclusive
									but appear in the PendPersonsCoverage at the same time. So we 
									need to use only one (depending on the class).

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 92
SET		@intJobsID 			= 1076
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_SDCC_S01_Pending_EOI_Coverage_ESO]	@intEmployersID, 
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

	SET 	@intEmployersID		= 92
	SET		@intJobsID 			= 1076
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/

DECLARE @tblPendingEOI Table
		(  
		PersonsID int,  
		PendingPersRecordID int,
		ProductBAFFCode varchar(20),
		OptionBAFFCode varchar(20)
		)
 

SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_SDCC_S01_Pending_EOI_Coverage_ESO'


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
		Additional Mapping (if any)
*************************************************************************/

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
	Update EErequestedLifeVolume
*************************************************************************/

SET @varLogMsg = 'Update EErequestedLifeVolume starting with Product 15 Option 1 or 2'

UPDATE	DO
SET		DO.[EERequestedLifeVolume] 	= ISNULL(PC.Volume,0)
FROM 	DataOutSDCCS01PendingCoverageESO DO
		INNER JOIN PersonCoverage50 PC
			ON  PC.[EmployersID] 			= DO.[mapEmployersID]
			AND PC.[PersonsID]				= DO.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID] 			= PC.[EmployersID]
			AND PROD.[ProductsID] 			= PC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON  OPT.[EmployersID] 			= PC.[EmployersID]
			AND OPT.[ProductsID] 			= PC.[ProductsID]
			AND OPT.[OptionsID] 			= PC.[OptionsID]
WHERE	DO.[mapJobsID] 						= @intJobsID 
AND		PROD.[EmployerKey] 					= ('15')
AND		OPT.[EmployerKey] 					in ('1', '2')
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

SET @varLogMsg = 'Add to EErequestedLifeVolume Product 14 Option 2'


-- TD #2917 -- Added Persons50 and camClasses table to the join for PROD 14 and 8 so that only
--             one product will be used to compute the volume since they are mutually exclusive.
UPDATE	DO
SET		DO.[EERequestedLifeVolume] 	= ISNULL(DO.[EERequestedLifeVolume],0) + ISNULL(PPC.Volume,0),
		DO.[EELifeAmtToBeUnderwritten] = ISNULL(DO.[EERequestedLifeVolume],0) + ISNULL(PPC.Volume,0)  - 100000  -- (100000 is GI)
FROM 	DataOutSDCCS01PendingCoverageESO DO
		INNER JOIN Persons50 P
			ON  P.[EmployersID] 			= DO.[mapEmployersID]
			AND P.[PersonsID]				= DO.[PersonsID]
		INNER JOIN camClasses CLASS
			ON  P.[EmployersID] 			= CLASS.[EmployersID]
			AND P.[eeClassID]				= CLASS.[eeClassID]
			AND CLASS.[EmployerKey]	IN ('1','2','3','15','18','19','20','22','47','48','49','50')
		INNER JOIN PendingPersCoverage50 PPC
			ON  PPC.[EmployersID] 			= DO.[mapEmployersID]
			AND PPC.[PersonsID]				= DO.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID] 			= PPC.[EmployersID]
			AND PROD.[ProductsID] 			= PPC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON  OPT.[EmployersID] 			= PPC.[EmployersID]
			AND OPT.[ProductsID] 			= PPC.[ProductsID]
			AND OPT.[OptionsID] 			= PPC.[OptionsID]
WHERE	DO.[mapJobsID] 						= @intJobsID 
AND		PROD.[EmployerKey] 					= ('14')
AND		OPT.[EmployerKey] 					= ('2')
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

SET @varLogMsg = 'Add to EErequestedLifeVolume Product 8 Option 2'

UPDATE	DO
SET		DO.[EERequestedLifeVolume] 	= ISNULL(DO.[EERequestedLifeVolume],0) + ISNULL(PPC.Volume,0),
		DO.[EELifeAmtToBeUnderwritten] = ISNULL(DO.[EERequestedLifeVolume],0) + ISNULL(PPC.Volume,0)  - 100000  -- (100000 is GI)
FROM 	DataOutSDCCS01PendingCoverageESO DO
		INNER JOIN Persons50 P
			ON  P.[EmployersID] 			= DO.[mapEmployersID]
			AND P.[PersonsID]				= DO.[PersonsID]
		INNER JOIN camClasses CLASS
			ON  P.[EmployersID] 			= CLASS.[EmployersID]
			AND P.[eeClassID]				= CLASS.[eeClassID]
			AND CLASS.[EmployerKey]	IN ('5','6','7','10')
		INNER JOIN PendingPersCoverage50 PPC
			ON  PPC.[EmployersID] 			= DO.[mapEmployersID]
			AND PPC.[PersonsID]				= DO.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID] 			= PPC.[EmployersID]
			AND PROD.[ProductsID] 			= PPC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON  OPT.[EmployersID] 			= PPC.[EmployersID]
			AND OPT.[ProductsID] 			= PPC.[ProductsID]
			AND OPT.[OptionsID] 			= PPC.[OptionsID]
WHERE	DO.[mapJobsID] 						= @intJobsID 
AND		PROD.[EmployerKey] 					= ('8')
AND		OPT.[EmployerKey] 					= ('2')
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/*************************************************************************
	Update EELifeAmtToBeUnderwritten
*************************************************************************/
/*
UPDATE	DO
SET		DO.[EELifeAmtToBeUnderwritten] 	= 
		CASE 
			WHEN cast(ISNULL(DO.[EERequestedLifeVolume],0) as decimal) - cast(ISNULL(DO.[EECurrentLifeVolume],0) as decimal) < 1 THEN 0
			ELSE cast(ISNULL(DO.[EERequestedLifeVolume],0) as decimal) - cast(ISNULL(DO.[EECurrentLifeVolume],0) as decimal)
		END
FROM 	DataOutSDCCS01PendingCoverageESO DO
WHERE	DO.[mapJobsID] 						= @intJobsID 

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update EELifeAmtToBeUnderwritten', 1, -1, @@ERROR

*/
/*************************************************************************
	Update 	EERequestedLTDVolume
*************************************************************************/

UPDATE	DO
SET		DO.[EERequestedLTDVolume] = '60'
FROM	DataOutSDCCS01PendingCoverageESO	 DO
		INNER JOIN PendingPersCoverage50 PPC
			ON  PPC.[EmployersID] 			= DO.[mapEmployersID]
			AND PPC.[PersonsID]				= DO.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID] 			= PPC.[EmployersID]
			AND PROD.[ProductsID] 			= PPC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON  OPT.[EmployersID] 			= PPC.[EmployersID]
			AND OPT.[ProductsID] 			= PPC.[ProductsID]
			AND OPT.[OptionsID] 			= PPC.[OptionsID]
WHERE	DO.[mapJobsID] 						= @intJobsID 
AND		PROD.[EmployerKey] 					= ('6')
AND		OPT.[EmployerKey] 					= ('1')


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update EERequestedLTDVolume', 1, -1, @@ERROR

/*************************************************************************
	Update 	EERequestedSTDVolume
*************************************************************************/

UPDATE	DO
SET		DO.[EERequestedSTDVolume] = '60'
FROM	DataOutSDCCS01PendingCoverageESO	 DO
		INNER JOIN PendingPersCoverage50 PPC
			ON  PPC.[EmployersID] 			= DO.[mapEmployersID]
			AND PPC.[PersonsID]				= DO.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID] 			= PPC.[EmployersID]
			AND PROD.[ProductsID] 			= PPC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON  OPT.[EmployersID] 			= PPC.[EmployersID]
			AND OPT.[ProductsID] 			= PPC.[ProductsID]
			AND OPT.[OptionsID] 			= PPC.[OptionsID]
WHERE	DO.[mapJobsID] 						= @intJobsID 
AND		PROD.[EmployerKey] 					= ('5')
AND		OPT.[EmployerKey] 					= ('1')


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update EERequestedLTDVolume', 1, -1, @@ERROR

/*************************************************************************
	Set any Negative EELifeAmtToBeUnderwritten
	to Zero
*************************************************************************/
UPDATE	DO
SET		DO.[EELifeAmtToBeUnderwritten] = '0'
FROM	DataOutSDCCS01PendingCoverageESO DO
WHERE	Cast(DO.[EELifeAmtToBeUnderwritten] as Decimal(18,2)) < 0
AND		DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Set any Negative EEVoluntaryLifeAmtToBeUnderwritten to Zero', 1, -1, @@ERROR
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Set any Negative CHVoluntaryLifeAmtToBeUnderwritten to Zero', 1, -1, @@ERROR

	
/*************************************************************************
	Update Current Volume, Requested Volume and Amt to be underwritten to
	NULLs if Requested Volume is zero
*************************************************************************/
UPDATE	DO
SET		DO.[EELifeAmtToBeUnderwritten] = NULL,
		DO.[EECurrentLifeVolume] = NULL,
		DO.[EERequestedLifeVolume] = NULL
FROM	DataOutSDCCS01PendingCoverageESO DO
WHERE	Cast(DO.[EERequestedLifeVolume] as Decimal(18,2)) = 0
AND		DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Set all EE Vol to zero if NULL', 1, -1, @@ERROR

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Set all CH Vol to zero if NULL', 1, -1, @@ERROR


/*************************************************************************
	Update address to use mailing address if exists in PersonAdditionalInfo
	table.
*************************************************************************/
UPDATE	DO
SET		DO.[EEStreetAddress1] 	= UPPER(PAI.[MailingAddress]),
		DO.[EEStreetAddress2] 	= UPPER(PAI.[MailingAddress1]),
		DO.[EECity]				= UPPER(PAI.[MailingCity]),
		DO.[EEState]			= UPPER(PAI.[MailingState]),
		DO.[EEZipCode]			= PAI.[MailingZip],
		DO.[EECountry]			= 
				CASE WHEN PAI.[MailingState] = 'FC' THEN UPPER(PAI.[MailingCountry])
	 				WHEN PAI.[MailingState] in ('AB','BC','MB','NB','NL','NT','NS','NU','ON','PE','QC','SK','YT') THEN 'CANADA'
	 			ELSE 'USA'
				END
FROM 	DataOutSDCCS01PendingCoverageESO DO
		INNER JOIN PersonAdditionalInfo50 AS PAI
			ON  PAI.[EmployersID] 			= DO.[mapEmployersID]
			AND PAI.[PersonsID]				= DO.[PersonsID]
			AND PAI.[MailingAddress]	IS NOT NULL
WHERE	DO.[mapJobsID] 						= @intJobsID 


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update mailing address', 1, -1, @@ERROR


/*************************************************************************
	Update EECurrentLTDVolume if person has record in PendingPersCoverage
*************************************************************************/
UPDATE	DO
SET		DO.[EECurrentLTDVolume] 	=  '1'
FROM 	DataOutSDCCS01PendingCoverageESO DO
		INNER JOIN PendingPersCoverage50 AS PAI
			ON  PAI.[EmployersID] 			= DO.[mapEmployersID]
			AND PAI.[PersonsID]				= DO.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON  PROD.[EmployersID] 			= PAI.[EmployersID]
			AND PROD.[ProductsID] 			= PAI.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON  OPT.[EmployersID] 			= PAI.[EmployersID]
			AND OPT.[ProductsID] 			= PAI.[ProductsID]
			AND OPT.[OptionsID] 			= PAI.[OptionsID]
WHERE	DO.[mapJobsID] 						= @intJobsID 
AND		PROD.[EmployerKey] 					IN ('5')	
AND		OPT.[EmployerKey] 					IN ('1')

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update mailing address', 1, -1, @@ERROR

/*************************************************************************
BUSINESS RULE
*************************************************************************/

SET @varLogMsg = 'Business Rules'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSDCCS01PendingCoverageESO', 'EEBirthDate',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutSDCCS01PendingCoverageESO', 'EEHireDate',	101

EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutSDCCS01PendingCoverageESO', 'EESalary'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutSDCCS01PendingCoverageESO', 'EECurrentLifeVolume'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutSDCCS01PendingCoverageESO', 'EERequestedLifeVolume'
EXEC sp_br_RoundToWholeNumber 	@intEmployersID, @intJobsID, 'DataOutSDCCS01PendingCoverageESO', 'EELifeAmtToBeUnderwritten'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
				Flag the New Records with a N
		*********************************************/
		SET @varLogMsg = 'sp_Change_Mark_New_Records'
		
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 0,
											@intAddBackChange	= 0



											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

		
		
		SET @varLogMsg = 'Track Changes Logic'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

	END
	

/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
--EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'DependentCareEligDate',				999, 	0

/*
SET @varLogMsg = 'Term add-back Formatting'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'
*/

/*************************************************************************
	Remove records from file with no Pending Vol
*************************************************************************/
UPDATE	DO
SET		ErrorFlag = '1'
FROM	DataOutSDCCS01PendingCoverageESO DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		ISNULL(DO.[EELifeAmtToBeUnderwritten],'0') = '0'
AND		ISNULL(DO.[EERequestedLTDVolume],'0') = '0'
AND		ISNULL(DO.[EERequestedSTDVolume],'0') = '0'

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
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
