CREATE PROCEDURE stage.sp_JobLogic_Brevard_County_C14_Cornerstone_FSA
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
Purpose :	This Proc will run Job specific logic for the Proprietary data feed from **Employer** to **Carrier**

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		04/18/2006

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= xx
SET		@intJobsID 			= xxx
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Brevard_County_C14_Cornerstone_FSA]	@intEmployersID, 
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

	SET 	@intEmployersID		= 43
	SET		@intJobsID 			= 1108
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Brevard_County_C14_Cornerstone_FSA'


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

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBrevardC14CornerstoneFSA', 'StatusDate', 101, 0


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
											@vcAdditionalClause	= ' AND ISNULL(A.[ProductBAFFCode], '''') 	= 	ISNULL(B.[ProductBAFFCode], '''') ',
											@intAddBackTerm		= 1,
											@intAddBackChange	= 0



											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

		/**********************************************************************************************	
				Set Coverage End Date for termed records
		**********************************************************************************************/
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutBrevardC14CornerstoneFSA',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'StatusDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '19',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutBrevardC14CornerstoneFSA',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'StatusDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '20',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101
		

		/**********************************************************************************************	
				Update Demographic Information from Campus for Records added back
				from the Archive data table.
		**********************************************************************************************/
		
		UPDATE	DO
		SET		[LastName]	= P.[LastName],
				[FirstName]	= P.[FirstName],
				[Status]	= CASE P.[eePersonStatusID]
								WHEN '4'  THEN 'L'
								WHEN '10' THEN 'L'
								ELSE 'T'
							  END,
				[Address1]	= P.[Address],
				[Address2]	= P.[Address2],
				[City]		= P.[City],
				[State]		= P.[State],
				[ZipCode]	= P.[Zip],
				[Phone]		= P.[HomePhone]
		FROM	DataOutBrevardC14CornerstoneFSA DO
		INNER JOIN Persons50 P
			ON  P.[mapJobsID] = DO.[mapJobsID]
			AND P.[PersonsID] = DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
			AND DO.[ActionFlag] = 'T'		
		
		
		
		/*************************************************************************
					Field C - Status
		*************************************************************************/
		SET @varLogMsg = 'Update Field C for active EEs with termed coverage'

		UPDATE DO
		SET 	Status					=	'T'		-- Field C
		FROM 	DataOutBrevardC14CornerstoneFSA AS DO
		INNER JOIN Persons50 AS P
			ON  DO.[mapJobsID] 			= 	P.[mapJobsID] 	
			AND DO.[PersonsID] 			= 	P.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC
			ON 	PC.[EmployersID]		=	P.[EmployersID]
			AND PC.[PersonsID] 			= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON 	PROD.[EmployersID]		=	PC.[EmployersID]
			AND PROD.[ProductsID] 		= 	PC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON 	OPT.[EmployersID]		=	PC.[EmployersID]
			AND OPT.[ProductsID] 		= 	PC.[ProductsID]
			AND OPT.[OptionsID] 		= 	PC.[OptionsID]
		WHERE 	DO.mapJobsID = @intJobsID
			AND P.[eePersonStatusID]	= '14'
			AND PROD.[EmployerKey]		= DO.[ProductBAFFCode]
			AND OPT.[EmployerKey]		= '3'
			AND PC.[CoverageEndDate]	IS NOT NULL
		
		
		/*************************************************************************
					Field D - StatusDate
		*************************************************************************/
		SET @varLogMsg = 'Update Field D'

		UPDATE DO
		SET 	StatusDate				=	P.[TerminationDate]		-- Field D
		FROM 	DataOutBrevardC14CornerstoneFSA AS DO
		INNER JOIN Persons50 AS P
			ON  DO.[mapJobsID] 			= 	P.[mapJobsID] 	
			AND DO.[PersonsID] 			= 	P.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC
			ON 	PC.[EmployersID]		=	P.[EmployersID]
			AND PC.[PersonsID] 			= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON 	PROD.[EmployersID]		=	PC.[EmployersID]
			AND PROD.[ProductsID] 		= 	PC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON 	OPT.[EmployersID]		=	PC.[EmployersID]
			AND OPT.[ProductsID] 		= 	PC.[ProductsID]
			AND OPT.[OptionsID] 		= 	PC.[OptionsID]
		WHERE 	DO.mapJobsID = @intJobsID
			AND P.[eePersonStatusID]	IN ('1','7')
			AND PROD.[EmployerKey]		IN ('19','20')
			AND OPT.[EmployerKey]		= '3'

		UPDATE DO
		SET 	StatusDate				=	P.[LeaveofAbsenceDate]		-- Field D
		FROM 	DataOutBrevardC14CornerstoneFSA AS DO
		INNER JOIN Persons50 AS P
			ON  DO.[mapJobsID] 			= 	P.[mapJobsID] 	
			AND DO.[PersonsID] 			= 	P.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC
			ON 	PC.[EmployersID]		=	P.[EmployersID]
			AND PC.[PersonsID] 			= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON 	PROD.[EmployersID]		=	PC.[EmployersID]
			AND PROD.[ProductsID] 		= 	PC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON 	OPT.[EmployersID]		=	PC.[EmployersID]
			AND OPT.[ProductsID] 		= 	PC.[ProductsID]
			AND OPT.[OptionsID] 		= 	PC.[OptionsID]
		WHERE 	DO.mapJobsID = @intJobsID
			AND P.[eePersonStatusID]	IN ('4','10')
			AND PROD.[EmployerKey]		IN ('19','20')
			AND OPT.[EmployerKey]		= '3'

		UPDATE DO
		SET 	StatusDate				=	Cast(dbo.mapMaxDate(PC.[CoverageBeginDate],PC.[CoverageChangeDate]) as varchar)		-- Field D
		FROM 	DataOutBrevardC14CornerstoneFSA AS DO
		INNER JOIN Persons50 AS P
			ON  DO.[mapJobsID] 			= 	P.[mapJobsID] 	
			AND DO.[PersonsID] 			= 	P.[PersonsID]
		INNER JOIN PersonCoverage50 AS PC
			ON 	PC.[EmployersID]		=	P.[EmployersID]
			AND PC.[PersonsID] 			= 	P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON 	PROD.[EmployersID]		=	PC.[EmployersID]
			AND PROD.[ProductsID] 		= 	PC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON 	OPT.[EmployersID]		=	PC.[EmployersID]
			AND OPT.[ProductsID] 		= 	PC.[ProductsID]
			AND OPT.[OptionsID] 		= 	PC.[OptionsID]
		WHERE 	DO.mapJobsID = @intJobsID
			AND P.[eePersonStatusID]	= '14'
			AND PROD.[EmployerKey]		= DO.[ProductBAFFCode]
			AND OPT.[EmployerKey]		= '3'
		
		
		/**********************************************************************************************	
				Do not send terms more than once
		**********************************************************************************************/
		UPDATE	DO
		SET		[ErrorFlag] = 98
		FROM	DataOutBrevardC14CornerstoneFSA AS DO
		INNER JOIN ArchiveDataOutBrevardC14CornerstoneFSA AS ADO
			ON 	ADO.[mapJobsID] 		= 	DO.[mapJobsID]
			AND	ADO.[PersonsID]			= 	DO.[PersonsID]
			AND	ADO.[ProductBAFFCode]	= 	DO.[ProductBAFFCode]
			AND	ADO.[ActionFlag]	 	= 	DO.[ActionFlag]
		WHERE	DO.[mapJobsID] = @intJobsID
			AND	DO.[ErrorFlag] IS NULL
			AND	DO.[ActionFlag] = 'T'
		
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		
		
		
		SET @varLogMsg = 'Track Changes Logic'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
		
	END
	

/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBrevardC14CornerstoneFSA', 'StatusDate', 101, 0

SET @varLogMsg = 'Term add-back Formatting'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'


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
