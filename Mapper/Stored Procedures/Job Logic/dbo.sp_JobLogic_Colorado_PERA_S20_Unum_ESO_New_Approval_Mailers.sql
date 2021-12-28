CREATE PROCEDURE stage.sp_JobLogic_Colorado_PERA_S20_Unum_ESO_New_Approval_Mailers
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
Purpose :	This Proc will run Job specific logic for the Proprietary data
			feed from CoPERA to ESO for New Approval Mailers

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		05/09/2005

History:	Richard W Collins		05/09/2005	Created

			Richard W Collins		Removed Dynamic Mapping and added Insert / Select code directly to Stored procedure
									Added code to Update Country Code in a seperate statement.

			Richard W Collins		07/31/2006	Modified
			Converted to DP.NET

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 68
SET		@intJobsID 			= 689
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Colorado_PERA_S20_Unum_ESO_New_Approval_Mailers]	@intEmployersID, 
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

	SET 	@intEmployersID		= 68
	SET		@intJobsID 			= 689
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Colorado_PERA_S20_Unum_ESO_New_Approval_Mailers'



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
BUSINESS RULE
*************************************************************************/

SET @varLogMsg = 'Business Rules'

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPERAC05UnumESO', 'MiscField4',	101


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
											@intAddBackChange	= 1


											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

		
		SET @varLogMsg = 'Track Changes Logic'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

	END
	
/**********************************************************************************************	
	ISD 2005.03
	
	Include members who increase coverage on Plan #1
	 - Err out those added back from change which did not increase.
	
**********************************************************************************************/
UPDATE	DO
SET		DO.[ErrorFlag] = '2'
FROM	DataOutPERAC05UnumESO DO
JOIN	ArchiveDataOutPERAC05UnumESO ADO
		ON	DO.[MapperID]		=	ADO.[MapperID]
		AND	DO.[mapJobsID]		= 	ADO.[mapJobsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		ISNULL(DO.[ErrorFlag],'') = ''
AND		ADO.[MiscField2] >= DO.[MiscField2]

/**********************************************************************************************	
	ISD 2005.03
	
	Error out Coverages with ProductStartDate prior to 4/1/2005
		
**********************************************************************************************/
UPDATE	DO
SET		DO.[ErrorFlag] = '3'
FROM	DataOutPERAC05UnumESO DO
JOIN	Persons50 AS P	
		ON	P.[mapJobsID] 		= 	DO.[mapJobsID]
		AND	P.[MapperID]		=	DO.[MapperID]
JOIN 	PersonCoverage50 AS PC
		ON  PC.[EmployersID] 	= 	P.[EmployersID]
		AND PC.[PersonsID] 		= 	P.[PersonsID]
JOIN 	camProducts AS PROD
		ON  PROD.[EmployersID] 	= 	PC.[EmployersID]
		AND PROD.[ProductsID] 	=	PC.[ProductsID]
		AND	PROD.[EmployerKey]  = 	14
JOIN 	camOptions AS OPT
		ON  OPT.[EmployersID] 	= 	PC.[EmployersID]
		AND OPT.[ProductsID] 	=	PC.[ProductsID]
		AND OPT.[OptionsID] 	= 	PC.[OptionsID]
		AND	OPT.[OptOutFlag]	= 	0
WHERE	DO.[mapJobsID] 			= 	@intJobsID
AND		ISNULL(DO.[ErrorFlag],'') = ''
AND		Cast(PC.[CoverageBeginDate] as datetime) <= Cast('4/1/2005' as datetime)


/**********************************************************************************************	
	TD #4013
	
	Err out terminations	
**********************************************************************************************/
UPDATE	DO
SET		DO.[ErrorFlag] = '4'
FROM	DataOutPERAC05UnumESO DO
JOIN	Persons50 AS P	
		ON	P.[mapJobsID] 		= 	DO.[mapJobsID]
		AND	P.[MapperID]		=	DO.[MapperID]
JOIN 	PersonCoverage50 AS PC
		ON  PC.[EmployersID] 	= 	P.[EmployersID]
		AND PC.[PersonsID] 		= 	P.[PersonsID]
JOIN 	camProducts AS PROD
		ON  PROD.[EmployersID] 	= 	PC.[EmployersID]
		AND PROD.[ProductsID] 	=	PC.[ProductsID]
		AND	PROD.[EmployerKey]  = 	14
JOIN 	camOptions AS OPT
		ON  OPT.[EmployersID] 	= 	PC.[EmployersID]
		AND OPT.[ProductsID] 	=	PC.[ProductsID]
		AND OPT.[OptionsID] 	= 	PC.[OptionsID]
		AND	OPT.[OptOutFlag]	= 	0
WHERE	DO.[mapJobsID] 			= 	@intJobsID
AND		ISNULL(DO.[ErrorFlag],'') = ''
AND		ISNULL(PC.[CoverageEndDate],'') <> ''


/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/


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
