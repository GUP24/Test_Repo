CREATE PROCEDURE stage.sp_JobLogic_Ptek_C02_Metlife_Med_Dent_Vision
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
			data feed from Ptek to Metlife Medical, Dental and Vision Product

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Christopher Richards		10/29/2001

History:	Richard W Collins			07/31/2006
			Converted to DP.NET

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 1
SET		@intJobsID 			= 106
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Ptek_C02_Metlife_Med_Dent_Vision]	@intEmployersID, 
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

DECLARE	@dteProductPlanStartDate	datetime
/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 1
	SET		@intJobsID 			= 106
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Ptek_C02_Metlife_Med_Dent_Vision'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'sp_DATAOUT_Ptek_C02_Metlife'

EXEC sp_DATAOUT_Ptek_C02_Metlife	@intEmployersID, @intJobsID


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

EXEC sp_Conversion	@intEmployersID, @intJobsID, 'DataOutPtekC02MetLifeSubscriber'
EXEC sp_Conversion 	@intEmployersID, @intJobsID, 'DataOutPtekC02MetLifeDependent'
	

							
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

EXEC sp_br_SSN_To_AllNumeric @intEmployersID, @intJobsID, 'DataOutPtekC02MetLifeSubscriber', 'EmployeeNumber'
EXEC sp_br_SSN_To_AllNumeric @intEmployersID, @intJobsID, 'DataOutPtekC02MetLifeSubscriber', 'MemberSocialSecurityNumber'
EXEC sp_br_SSN_To_AllNumeric @intEmployersID, @intJobsID, 'DataOutPtekC02MetLifeDependent', 'EmployeeNumber'
EXEC sp_br_SSN_To_AllNumeric @intEmployersID, @intJobsID, 'DataOutPtekC02MetLifeDependent', 'MemberSocialSecurityNumber'


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

--Term the People that have Coverages that have ended last year
SELECT	@dteProductPlanStartDate = ProductPlanStartDate
FROM	camProducts
WHERE	EmployerKey = '1'		--Medical

UPDATE 	DataOutPtekC02MetLifeSubscriber
SET 	ErrorFlag = -1
WHERE 	mapJobsID = @intJobsID
AND		(
			CoverageStopDate1 IS NOT NULL
		AND	CAST(CoverageStopDate1 as datetime) < @dteProductPlanStartDate
		)

UPDATE 	DataOutPtekC02MetLifeDependent
SET 	ErrorFlag = -1
WHERE 	mapJobsID = @intJobsID
AND		(
			CoverageStopDate1 IS NOT NULL
		AND	CAST(CoverageStopDate1 as datetime) < @dteProductPlanStartDate
		)


EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC02MetLifeSubscriber','EmployeeEmploymentDate',999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC02MetLifeSubscriber','MemberDateOfBirth',999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC02MetLifeSubscriber','CoverageStartDate1',999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC02MetLifeSubscriber','CoverageStopDate1',999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC02MetLifeDependent','MemberDateOfBirth',999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC02MetLifeDependent','CoverageStartDate1',999
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPtekC02MetLifeDependent','CoverageStopDate1',999


/*************************************************************************
BUSINESS RULES
*************************************************************************/
exec sp_br_ZeroPad	@intEmployersID, @intJobsID

UPDATE 	DataOutPtekC02MetLifeSubscriber
SET 	ErrorFlag = -1
WHERE 	mapJobsID = @intJobsID
AND		OptionsID = 21

UPDATE 	DataOutPtekC02MetLifeDependent
SET 	ErrorFlag = -1
WHERE 	mapJobsID = @intJobsID
AND		OptionsID = 21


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
		
		
		--Error out all the people who have already been sent 2 times (ActionFlag = 2)
		UPDATE	DO
		SET		ErrorFlag = '-1'
		FROM	DataOutPtekC02MetLifeSubscriber DO
				INNER JOIN ArchiveDataOutPtekC02MetLifeSubscriber ADO 
					ON DO.MapperID = ADO.MapperID
					AND DO.mapJobsID = ADO.mapJobsID
					AND	DO.CoverageStopDate1 = ADO.CoverageStopDate1
		WHERE	DO.mapJobsID = @intJobsID
		AND		DO.CoverageStopDate1 IS NOT NULL
		AND		DATEDIFF(d,CAST(
								(
								SUBSTRING(DO.CoverageStopDate1,1,2) + '/' + 
								SUBSTRING(DO.CoverageStopDate1,3,2) + '/' + 
								SUBSTRING(DO.CoverageStopDate1,5,4)
								)
								AS datetime),GETDATE()) > 60
		
		
		--Error out all the people who have already been sent 2 times (ActionFlag = 2)
		UPDATE	DO
		SET		ErrorFlag = '-1'
		FROM	DataOutPtekC02MetLifeDependent DO
				INNER JOIN ArchiveDataOutPtekC02MetLifeDependent ADO 
					ON DO.MapperID = ADO.MapperID
					AND DO.mapJobsID = ADO.mapJobsID
					AND	DO.CoverageStopDate1 = ADO.CoverageStopDate1
		WHERE	DO.mapJobsID = @intJobsID
		AND		DO.CoverageStopDate1 IS NOT NULL
		AND		DATEDIFF(d,CAST(
								(
								SUBSTRING(DO.CoverageStopDate1,1,2) + '/' + 
								SUBSTRING(DO.CoverageStopDate1,3,2) + '/' + 
								SUBSTRING(DO.CoverageStopDate1,5,4)
								)
								AS datetime),GETDATE()) > 60
		
		
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 1
				GOTO ERRORHANDLER
			END
			
		
		/**********************************************************************************************	
		--		Set Coverage End Date for termed records
		**********************************************************************************************/
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		exec 	sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutPtekC02MetLifeSubscriber',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'CoverageStopDate1',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '45',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '1',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 999
									
		exec 	sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutPtekC02MetLifeDependent',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'CoverageStopDate1',
									@intCoverageDate		= 2,
									@varCampusVersionTable	= '45',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '1',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 999
		
		SET @varLogMsg = 'Track Changes Logic'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

	END


	
--Put this after the Track Changes to error people who didn't have metlife this year.
UPDATE 	DataOutPtekC02MetLifeSubscriber
SET 	ErrorFlag = -1
WHERE 	mapJobsID = @intJobsID
AND		ISDATE(CoverageStopDate1) = 0
AND		(
			CoverageStopDate1 IS NOT NULL
		AND	CAST((SUBSTRING(CoverageStopDate1,1,2) + '/' + SUBSTRING(CoverageStopDate1,3,2) + '/' + SUBSTRING(CoverageStopDate1,5,4)) as datetime) < @dteProductPlanStartDate
		)

UPDATE 	DataOutPtekC02MetLifeDependent
SET 	ErrorFlag = -1
WHERE 	mapJobsID = @intJobsID
AND		ISDATE(CoverageStopDate1) = 0
AND		(
			CoverageStopDate1 IS NOT NULL
		AND	CAST((SUBSTRING(CoverageStopDate1,1,2) + '/' + SUBSTRING(CoverageStopDate1,3,2) + '/' + SUBSTRING(CoverageStopDate1,5,4)) as datetime) < @dteProductPlanStartDate
		)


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
