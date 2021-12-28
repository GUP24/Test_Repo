CREATE PROCEDURE stage.sp_JobLogic_Orion_C03_Humana_STD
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
Purpose :	This Proc will run Job specific logic for the Proprietary data feed from **Orion Campus** to **Humana**

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Gopala				11/19/2006
			Gopala				03/26/2007	Modified
								Added new REF02 mapping per TD #2226
								
			Gopala				12/26/2007	Modified
								Tightened the join for BenefitID and CategoryID

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 95
SET		@intJobsID 			= 976
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Orion_C03_Humana_STD]	@intEmployersID, 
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

	SET 	@intEmployersID		= 95
	SET		@intJobsID 			= 976
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Orion_C03_Humana_STD'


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


/*
Update Benefit ID if Medical Option = 99   (TD #2226)
*/
		UPDATE	DO
		SET		[BenefitID] 			= '002'
		FROM	DataOutOrionC03HumanaSTD DO
				INNER JOIN Persons50 AS P			ON 	P.[mapJobsID] 		= 	DO.[mapJobsID]
													AND P.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN PersonCoverage50 AS PC 	ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
													AND PC.[PersonsID] 		= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD 		ON 	PC.[ProductsID]		= 	PROD.[ProductsID]
													AND	PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
													AND	PROD.[EmployerKey] 	= 	'1'
				INNER JOIN camOptions  AS OPT 		ON 	PC.[ProductsID]		= 	OPT.[ProductsID]
													AND PC.[OptionsID]		=	OPT.[OptionsID]
													AND	OPT.[EmployerKey] 	= 	'99'
		WHERE	DO.[mapJobsID] = @intJobsID

/*
Update Category ID if Medical Option = 99  (TD #2226)
*/
		UPDATE	DO
		SET		[CategoryID] 			= 
				CASE
					WHEN [CategoryID] = '001' THEN '009'
					WHEN [CategoryID] = '002' THEN '010'
					WHEN [CategoryID] = '003' THEN '011'
					WHEN [CategoryID] = '004' THEN '012'
					WHEN [CategoryID] = '005' THEN '013'
					WHEN [CategoryID] = '006' THEN '014'
				END
		FROM	DataOutOrionC03HumanaSTD DO
				INNER JOIN Persons50 AS P			ON 	P.[mapJobsID] 		= 	DO.[mapJobsID]
													AND P.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN PersonCoverage50 AS PC 	ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
													AND PC.[PersonsID] 		= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD 		ON 	PC.[ProductsID]		= 	PROD.[ProductsID]
													AND	PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
													AND	PROD.[EmployerKey] 	= 	'1'
				INNER JOIN camOptions  AS OPT 		ON 	PC.[ProductsID]		= 	OPT.[ProductsID]
													AND PC.[OptionsID]		=	OPT.[OptionsID]
													AND	OPT.[EmployerKey] 	= 	'99'
		WHERE	DO.[mapJobsID] = @intJobsID


/*************************************************************************
BUSINESS RULE
*************************************************************************/

SET @varLogMsg = 'Business Rules'

EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutOrionC03HumanaSTD', 'SubscriberID', '-', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutOrionC03HumanaSTD', 'SubscriberSSN', '-', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutOrionC03HumanaSTD', 'SubscriberOldSSN', '-', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutOrionC03HumanaSTD', 'SSN', '-', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutOrionC03HumanaSTD', 'MemberID', '-', '', 0

UPDATE	DO
SET		FileCreationDate = CONVERT(varchar, GETDATE())
FROM	DataOutOrionC03HumanaSTD AS DO
WHERE	DO.mapEmployersID = @intEmployersID
AND		DO.mapJobsID = @intJobsID
AND		DO.FileCreationDate is NULL

UPDATE	DO
SET		FileCreationTime = CONVERT(varchar, GETDATE(),108)
FROM	DataOutOrionC03HumanaSTD AS DO
WHERE	DO.mapEmployersID = @intEmployersID
AND		DO.mapJobsID = @intJobsID
AND		DO.FileCreationTime is NULL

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
									@varTableName			= 'DataOutOrionC03HumanaSTD',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'BenefitTerminationDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '5',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 112
									
		/**********************************************************************************************	
				Set Benefit Termination Reason based on eePersonStatusID (for Terminated records only)
		**********************************************************************************************/
									
		UPDATE	DO
		SET		[BenefitTerminationReason] 			=
				CASE
					WHEN P.eePersonStatusID IN (1,5) THEN 'TER'
					WHEN P.eePersonStatusID IN (2) THEN '816'
					WHEN P.eePersonStatusID IN (3) THEN 'RA'
					WHEN P.eePersonStatusID IN (14) AND PC.[CoverageEndDate] IS NOT NULL THEN 'NE'
					ELSE CAST(P.eePersonStatusID as varchar)
				END
		FROM	DataOutOrionC03HumanaSTD DO
				INNER JOIN Persons50 AS P			ON 	P.[mapJobsID] 		= 	DO.[mapJobsID]
													AND P.[PersonsID] 		= 	DO.[PersonsID]
				INNER JOIN PersonCoverage50 AS PC 	ON 	PC.[mapJobsID] 		= 	DO.[mapJobsID]
													AND PC.[PersonsID] 		= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD 		ON 	PC.[ProductsID]		= 	PROD.[ProductsID]
													AND ISNULL(DO.[ProductBAFFCode], '') 	= 	PROD.[EmployerKey]
													AND	PROD.[EmployerKey] 					= 	'5'
		WHERE	DO.[mapJobsID] = @intJobsID
				AND	DO.[ActionFlag]	=	'T'

			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update Termination Reason', 1																

		/**********************************************************************************************	
						Do not send terms DataOut Records more than once
		**********************************************************************************************/
		
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutOrionC03HumanaSTD',
									@vcColumnName	= 'BenefitTerminationDate',
									@intTimeOrDays	= 1
									
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Do not send terms DataOut Records more than once', 1																

		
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
