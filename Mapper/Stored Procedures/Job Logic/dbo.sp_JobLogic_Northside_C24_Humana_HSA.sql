CREATE PROCEDURE [STAGE].[sp_JobLogic_Northside_C24_Humana_HSA]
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
			data feed from Northside to Humana HSA

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Gopala							10/22/2008	TD #3132

History:	Anthony							12/22/2008	TD #3296
											Format Time to 00-00-00

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 24
SET		@intJobsID 			= 1251
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 1


EXEC 	[dbo].[sp_JobLogic_Northside_C24_Humana_HSA]	@intEmployersID, 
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

	SET 	@intEmployersID		= 24
	SET		@intJobsID 			= 1251
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 1
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Northside_C24_Humana_HSA'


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
		Add Batch date and Time. 
*************************************************************************/
SET @varLogMsg = 'Additional Mapping - Add Batch date and Time'

DECLARE @varRunTime varchar(25)
DECLARE @varRunDate varchar(25)

SET @varRunTime  = (
SELECT 
 CASE WHEN len(cast(DATEPART (hh , getdate()) as varchar(2))) = 1 THEN 
	'0' + (select cast(DATEPART (hh , getdate()) as varchar(2))) 
	ELSE CAST(DATEPART (hh , getdate()) as varchar(2)) 
		END
+ '-' +
CASE 
	WHEN len(cast(DATEPART (mi , getdate()) as varchar(2))) = 1 THEN 
		'0' + (select cast(DATEPART (mi , getdate()) as varchar(2))) 
	ELSE CAST(DATEPART (mi , getdate()) as varchar(2))
	END
+ '-' +
CASE 
	WHEN len(cast(DATEPART (ss , getdate()) as varchar(2))) = 1 THEN 
		'0' + (select cast(DATEPART (ss , getdate()) as varchar(2))) 
	ELSE CAST(DATEPART (ss , getdate()) as varchar(2))
	END
)

SET @varRunDate  = CAST(GETDATE() as VARCHAR(25))

UPDATE	DO
SET		[FileCreationDate] 			= 	@varRunDate,
		[FileCreationTime] 			= 	'00-00-00',--@varRunTime,
		[TransactionCreationDate]	=	@varRunDate,
		[TransactionCreationTime]	=	'00-00-00' --@varRunTime
FROM	DataOutNISDC24HSA AS DO
WHERE	DO.[mapJobsID] = @intJobsID

UPDATE	DO
SET		[FileCreationDate] 	= @varRunDate,
		[FileCreationTime] 	= '00-00-00', --@varRunTime,
		[FileCreateDate] 	= @varRunDate
FROM	DataOutNISDC24HumanaHSATrailer AS DO
WHERE	DO.[mapJobsID] = @intJobsID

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
		Additional Conversion for CategoryID
*************************************************************************/

SET @varLogMsg = 'Category ID Coversion - Active'

UPDATE	DO
SET		[CategoryID] = car.[CategoryID]
FROM	DataOutNISDC24HSA AS DO
		INNER JOIN	PersonCoverage50 PC			ON	DO.[mapJobsID] = PC.[mapJobsID]
								AND	DO.[PersonsID]  = PC.[PersonsID]
		INNER JOIN	camProducts PROD			ON	PC.[ProductsID] = PROD.[ProductsID]
								AND 	PC.[EmployersID] = PROD.[EmployersID]
								AND	PROD.[EmployerKey] = '1'
		INNER JOIN 	camOptions AS OPT			ON  	OPT.[EmployersID] = PC.[EmployersID]
								AND 	OPT.[ProductsID] = PC.[ProductsID]
								AND 	OPT.[OptionsID] = PC.[OptionsID]
								AND 	OPT.[OptOutFlag] = 0
		INNER JOIN	carNISDC24HumanaHSA car		ON	PROD.[EmployerKey] = car.ProductsID
								AND OPT.[EmployerKey]  = car.[OptionsID]
								AND DO.[OrgField5ID] = car.[OrgField5ID]
								AND DO.[PayCycleID] = car.[PayCycleID]
WHERE	DO.[mapJobsID] = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

SET @varLogMsg = 'Category ID Coversion - Retirees'

UPDATE	DO
SET		[CategoryID] = car.[CategoryID]
FROM	DataOutNISDC24HSA AS DO
		INNER JOIN	PersonCoverage50 PC			ON	DO.[mapJobsID] = PC.[mapJobsID]
								AND	DO.[PersonsID]  = PC.[PersonsID]
		INNER JOIN	camProducts PROD			ON	PC.[ProductsID] = PROD.[ProductsID]
								AND 	PC.[EmployersID] = PROD.[EmployersID]
								AND	PROD.[EmployerKey] = '72'
		INNER JOIN 	camOptions AS OPT			ON  	OPT.[EmployersID] = PC.[EmployersID]
								AND 	OPT.[ProductsID] = PC.[ProductsID]
								AND 	OPT.[OptionsID] = PC.[OptionsID]
								AND 	OPT.[OptOutFlag] = 0
		INNER JOIN	carNISDC24HumanaHSA car		ON	PROD.[EmployerKey] = car.ProductsID
								AND OPT.[EmployerKey]  = car.[OptionsID]
								AND DO.[OrgField5ID] = car.[OrgField5ID]
								AND car.[PayCycleID] = '99'
WHERE	DO.[mapJobsID] = @intJobsID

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

EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutNISDC24HSA', 	'SubscriberID', '-', '', 0
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutNISDC24HSA', 	'SubscriberSSN', '-', '', 0
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutNISDC24HSA', 	'MemberSSN', '-', '', 0
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutNISDC24HSA', 	'MemberID', '-', '', 0

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC24HSA', 'FileCreationDate',	994, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC24HSA', 'TransactionCreationDate',	994, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC24HSA', 'MemberDateofBirth',	994, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC24HSA', 'DateOfHire',	994, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC24HSA', 'DateOfEligibility',	994, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC24HSA', 'DateOfTermination',	994, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC24HSA', 'CategoryEffectiveDate',	994, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC24HSA', 'CategoryEndDate',	994, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC24HSA', 'BenefitEffectiveDate',	994, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC24HSA', 'BenefitTerminationDate',	994, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC24HSA', 'CoverageTypeEffectiveDate',	994, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC24HSA', 'CoverageTypeTerminationDate',	994, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC24HSA', 'HSACLLBeginCalculationDate',	994, 	0

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC24HumanaHSATrailer', 'FileCreationDate',	994, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutNISDC24HumanaHSATrailer', 'FileCreateDate',	994, 	0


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
									@varTableName			= 'DataOutNISDC24HSA',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'DateOfTermination',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '1',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 112


		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutNISDC24HSA',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'DateOfTermination',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '72',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 112
									
		
		/**********************************************************************************************	
				Do not send term
		**********************************************************************************************/
			
	
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutNISDC24HSA',
									@vcColumnName	= 'DateOfTermination',
									@intTimeOrDays	= 1

		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		
		SET @varLogMsg = 'Track Changes Logic'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

	END
	

/*************************************************************************
	 HEADER / TRAILER
*************************************************************************/

SET @varLogMsg = 'HEADER / TRAILER'	

UPDATE DT
SET CustomerRawDataCount = (SELECT COUNT(*) FROM DataOutNISDC24HSA D WHERE D.mapJobsID = @intJobsID)
FROM DataOutNISDC24HumanaHSATrailer DT
WHERE	DT.[mapJobsID] = @intJobsID

IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg




RETURN


ERRORHANDLER:
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)
	
	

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