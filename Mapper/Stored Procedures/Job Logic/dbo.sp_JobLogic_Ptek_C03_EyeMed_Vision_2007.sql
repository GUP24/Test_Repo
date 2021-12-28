CREATE PROCEDURE stage.sp_JobLogic_Ptek_C03_EyeMed_Vision_2007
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
Purpose :	This Proc will run Job specific logic for the Proprietary
			data feed from Ptek to EyeMed Vision

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Christopher Richards		3/15/2002

History:	Thuy Bui					9/21/2005	TD #170
													Deirdre Dwane <ddwane>, 9/21/2005:  
													The isd change is about "Terminations shall be sent until the term 
													date passes" not just one time.
													
			Richard W Collins			07/31/2006	TD #922
													Converted to DP.NET
													
																
			Richard W Collins			09/12/2006	TD #1616
													Added logic to error out secondary subscriber
													when covered as a primary subscriber's dependent 
													and the secondary subscriber is an opt out.
													
			Richard W Collins			12/01/2006	TD #1948 (BAEDI) and ITG #45938
													Changed DataOut SP call to use new 2007 version

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 1
SET		@intJobsID 			= 108
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Ptek_C03_EyeMed_Vision_2007]	@intEmployersID, 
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

DECLARE @intNextYearMode 		int
/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 1
	SET		@intJobsID 			= 108
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Ptek_C03_EyeMed_Vision_2007'

SELECT @intNextYearMode = NextYearMode
FROM	mapJobsPrefs
WHERE	mapJobsID = @intJobsID


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'sp_DATAOUT_Ptek_C03_Eyemed_2007'

exec sp_DATAOUT_Ptek_C03_Eyemed_2007	@intEmployersID, 
										@intJobsID,
										@intNextYearMode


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

exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPtekC03EyemedDetail', 'MemberID', '-', NULL
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPtekC03EyemedDetail', 'ResponsibleMemberID', '-', NULL
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPtekC03EyemedDetail', 'SSN', '-', NULL
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPtekC03EyemedDetail', 'Telephone', '-', NULL
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPtekC03EyemedDetail', 'Telephone', '.', NULL
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPtekC03EyemedDetail', 'Telephone', ' ', NULL
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPtekC03EyemedDetail', 'Telephone', '(', NULL
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPtekC03EyemedDetail', 'Telephone', ')', NULL
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPtekC03EyemedDetail', 'Telephone', '_', NULL

exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPtekC03EyemedDetail', 'ZipCode', '-', NULL
exec sp_br_ReplaceField		@intEmployersID, @intJobsID, 'DataOutPtekC03EyemedDetail', 'ZipCode', ' ', NULL

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC03EyemedDetail', 'DateOfBirth', 999
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC03EyemedDetail', 'BenefitEffectiveDate', 999
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC03EyemedDetail', 'BenefitTermDate', 999

-- Change Middle Name to Middle Initial --
UPDATE 	DataOutPtekC03EyemedDetail
SET 	MiddleInitial = SUBSTRING(MiddleInitial,1,1)
WHERE 	mapEmployersID = @intEmployersID
AND	mapJobsID = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, @intJobsID


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
				Flag the New Records with a N
		*********************************************/
		SET @varLogMsg = 'sp_Change_Mark_New_Records'
		
		/*********************************************
		--Flag the New Records with a N
		*********************************************/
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
			
		
		/**********************************************************************************************	
		--		Set Coverage End Date for termed records
		**********************************************************************************************/
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		exec 	sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutPtekC03EyemedDetail',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'BenefitTermDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '45',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '1',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 999
									
		exec 	sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutPtekC03EyemedDetail',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'BenefitTermDate',
									@intCoverageDate		= 2,
									@varCampusVersionTable	= '45',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '1',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 999
		
		-- Fix the RelationCode for Term records added back in
			UPDATE 	DO
			SET	RelationshipCode = CASE ISNULL(D.eeDependentRelationID, -99)
							WHEN -99 THEN 'H'
							WHEN 1 THEN 'S'
							WHEN 2 THEN 'C'
							ELSE 'O'
						   END
			FROM DataOutPtekC03EyemedDetail DO
			LEFT OUTER JOIN Persons45 P on P.PersonsID = DO.PersonsID
			LEFT OUTER JOIN Dependents45 D on D.DependentsID = DO.DependentsID
		
		/**********************************************************************************************	
		
				Richard W Collins		09/15/2005		TD #170 (BAEDI)
				Terminations shall be sent until the term date passes and then drop off the file
				
		**********************************************************************************************/
		UPDATE	DO
		SET		DO.[ErrorFlag] = '30'
		FROM	DataOutPtekC03EyemedDetail DO
				INNER JOIN ArchiveDataOutPtekC03EyemedDetail ADO 	On	DO.[mapJobsID] 					= ADO.[mapJobsID]
																	AND	DO.[PersonsMapperID] 			= ADO.[PersonsMapperID]
																	AND	ISNULL(DO.[BenefitTermDate],'') = ISNULL(ADO.[BenefitTermDate],'')
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		Cast(left(DO.[BenefitTermDate],2) + '-' + substring(DO.[BenefitTermDate],3,2) + '-' + right(DO.[BenefitTermDate],4) as datetime) < dateadd(d,-1,getdate())
		AND		DO.[BenefitTermDate] IS NOT NULL

		
		SET @varLogMsg = 'Track Changes Logic'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

	END

/*************************************************************************
	Error Out Secondary Subscriber records
*************************************************************************/	

UPDATE 	DO2
SET		DO2.[ErrorFlag] = '55'
FROM	DataOutPtekC03EyemedDetail DO
		INNER JOIN DataOutPtekC03EyemedDetail DO2
			ON DO2.[mapJobsID] 	= DO.[mapJobsID]
			AND DO2.[SSN] 		= DO.[SSN]
			AND DO2.[DependentsID] IS NULL
			AND DO.[DependentsID] IS NOT NULL
		INNER JOIN Dependents45 D
			ON D.[mapJobsID] = DO.[mapJobsID]
			AND Replace(D.[SSN],'-','') = DO.[SSN]
			AND D.[eeDependentRelationID] in (2,8)
		INNER JOIN ArchiveDataOutPtekC03EyemedDetail ADO
			ON  DO2.[mapJobsID] 		= ADO.[mapJobsID]
			AND DO2.[PersonsID] 		= ADO.[PersonsID]
			AND ISNULL(ADO.[ActionFlag],'')	= 'T'
WHERE	DO.[mapJobsID] = @intJobsID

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
