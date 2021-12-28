CREATE PROCEDURE stage.sp_JobLogic_Alliance_C02_UHC_FSA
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
			FSA data feed from Alliance Care to UHC

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Gopala				12/11/2006		Created

History:	Richard Collins		01/11/2007		Modified	TD #2065 and ITG #46912
			Removed Decimal place from election/goal amount fields and configured Zero Pad

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 96
SET		@intJobsID 			= 988
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Alliance_C02_UHC_FSA]	@intEmployersID, 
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

	SET 	@intEmployersID		= 96
	SET		@intJobsID 			= 988
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Alliance_C02_UHC_FSA'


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
/** Contribution 1 
IF EE has both  BAFF Product 19 option 1 and BAFF Product 20 Option 1 
use contribution 1 fields for BAFF Product 19, Else use Contribution 1 
fields for whichever applicable.**/

		UPDATE	DO
		SET		[ContributionType1] 		= 'MED',
				[ContributionSourceCode1] 	= 'E',
				[ContributionSign1] 		= '+',
				[ContributionAmount1] 		= PC19.[PayPeriodCostPre]
		FROM	DataOutAllianceCareC02FSADetail DO
				INNER JOIN Persons50 P
					ON P.[mapJobsID] 					= 	DO.[mapJobsID]
						AND P.[PersonsID] 					= 	DO.[PersonsID]
				INNER JOIN PersonCoverage50 AS PC19	
					ON	DO.mapJobsID 					= 	PC19.mapJobsID
						AND	DO.mapEmployersID 			= 	PC19.EmployersID
						AND DO.PersonsID 				= 	PC19.PersonsID
				INNER JOIN camProducts AS PROD19	
					ON 	PROD19.[EmployersID] 			= 	PC19.[EmployersID]
						AND	PROD19.[ProductsID] 		= 	PC19.[ProductsID]
						AND	PROD19.[EmployerKey]  		= 	'19'
				INNER JOIN camOptions AS OPT19	
					ON 	OPT19.[EmployersID] 			= 	PC19.[EmployersID]
						AND	OPT19.[ProductsID] 			= 	PC19.[ProductsID]
						AND	OPT19.[OptionsID]			=	PC19.[OptionsID]
						AND	OPT19.[EmployerKey]  		= 	'1'
		WHERE	DO.[mapJobsID] = @intJobsID

		UPDATE	DO
		SET		[ContributionType1] 		= 'DEP',
				[ContributionSourceCode1] 	= 'E',
				[ContributionSign1] 		= '+',
				[ContributionAmount1] 		= PC20.[PayPeriodCostPre]
		FROM	DataOutAllianceCareC02FSADetail DO
				INNER JOIN Persons50 P
					ON P.[mapJobsID] 					= 	DO.[mapJobsID]
						AND P.[PersonsID] 					= 	DO.[PersonsID]
				INNER JOIN PersonCoverage50 AS PC19	
					ON	DO.mapJobsID 					= 	PC19.mapJobsID
						AND	DO.mapEmployersID 			= 	PC19.EmployersID
						AND DO.PersonsID 				= 	PC19.PersonsID
				INNER JOIN camProducts AS PROD19	
					ON 	PROD19.[EmployersID] 			= 	PC19.[EmployersID]
						AND	PROD19.[ProductsID] 		= 	PC19.[ProductsID]
						AND	PROD19.[EmployerKey]  		= 	'19'
				INNER JOIN camOptions AS OPT19	
					ON 	OPT19.[EmployersID] 			= 	PC19.[EmployersID]
						AND	OPT19.[ProductsID] 			= 	PC19.[ProductsID]
						AND	OPT19.[OptionsID]			=	PC19.[OptionsID]
						AND	OPT19.[EmployerKey]  		!= 	'1'
				INNER JOIN PersonCoverage50 AS PC20	
					ON	DO.mapJobsID = PC20.mapJobsID
						AND	DO.mapEmployersID 			= 	PC20.EmployersID
						AND DO.PersonsID 				= 	PC20.PersonsID
				INNER JOIN camProducts AS PROD20	
					ON 	PROD20.[EmployersID] 			= 	PC20.[EmployersID]
						AND	PROD20.[ProductsID] 		= 	PC20.[ProductsID]
						AND	PROD20.[EmployerKey]  		= 	'20'
				INNER JOIN camOptions AS OPT20	
					ON 	OPT20.[EmployersID] 			= 	PC20.[EmployersID]
						AND	OPT20.[ProductsID] 			= 	PC20.[ProductsID]
						AND	OPT20.[OptionsID]			=	PC20.[OptionsID]
						AND	OPT20.[EmployerKey]  		= 	'1'
		WHERE	DO.[mapJobsID] = @intJobsID

		

/** Contribution 2 
IF EE has both  BAFF Product 19 option 1 and BAFF Product 20 Option 1 
use contribution 1 fields for BAFF Product 20, Else use Contribution 1 
fields for whichever applicable.**/

		UPDATE	DO
		SET		[ContributionType2] 		= 'DEP',
				[ContributionSourceCode2] 	= 'E',
				[ContributionSign2] 		= '+',
				[ContributionAmount2] 		= PC20.[PayPeriodCostPre]
		FROM	DataOutAllianceCareC02FSADetail DO
				INNER JOIN Persons50 P
					ON P.[mapJobsID] 					= 	DO.[mapJobsID]
						AND P.[PersonsID] 					= 	DO.[PersonsID]
				INNER JOIN PersonCoverage50 AS PC19	
					ON	DO.mapJobsID 					= 	PC19.mapJobsID
						AND	DO.mapEmployersID 			= 	PC19.EmployersID
						AND DO.PersonsID 				= 	PC19.PersonsID
				INNER JOIN camProducts AS PROD19	
					ON 	PROD19.[EmployersID] 			= 	PC19.[EmployersID]
						AND	PROD19.[ProductsID] 		= 	PC19.[ProductsID]
						AND	PROD19.[EmployerKey]  		= 	'19'
				INNER JOIN camOptions AS OPT19	
					ON 	OPT19.[EmployersID] 			= 	PC19.[EmployersID]
						AND	OPT19.[ProductsID] 			= 	PC19.[ProductsID]
						AND	OPT19.[OptionsID]			=	PC19.[OptionsID]
						AND	OPT19.[EmployerKey]  		= 	'1'
				INNER JOIN PersonCoverage50 AS PC20	
					ON	DO.mapJobsID = PC20.mapJobsID
						AND	DO.mapEmployersID 			= 	PC20.EmployersID
						AND DO.PersonsID 				= 	PC20.PersonsID
				INNER JOIN camProducts AS PROD20	
					ON 	PROD20.[EmployersID] 			= 	PC20.[EmployersID]
						AND	PROD20.[ProductsID] 		= 	PC20.[ProductsID]
						AND	PROD20.[EmployerKey]  		= 	'20'
				INNER JOIN camOptions AS OPT20	
					ON 	OPT20.[EmployersID] 			= 	PC20.[EmployersID]
						AND	OPT20.[ProductsID] 			= 	PC20.[ProductsID]
						AND	OPT20.[OptionsID]			=	PC20.[OptionsID]
						AND	OPT20.[EmployerKey]  		= 	'1'
		WHERE	DO.[mapJobsID] = @intJobsID
		
/** Health Care
CoverageEndDate for BAFF Product 19, if applicable **/

		UPDATE	DO
		SET		[HealthCareTerminationDate] 			= 	PC19.[CoverageEndDate],
				[HealthCareElectionAmount]				=	PC19.[GoalAmount]
		FROM	DataOutAllianceCareC02FSADetail DO
				INNER JOIN Persons50 P
					ON P.[mapJobsID] 					= 	DO.[mapJobsID]
						AND P.[PersonsID] 					= 	DO.[PersonsID]
				INNER JOIN PersonCoverage50 AS PC19	
					ON	DO.mapJobsID 					= 	PC19.mapJobsID
						AND	DO.mapEmployersID 			= 	PC19.EmployersID
						AND DO.PersonsID 				= 	PC19.PersonsID
				INNER JOIN camProducts AS PROD19	
					ON 	PROD19.[EmployersID] 			= 	PC19.[EmployersID]
						AND	PROD19.[ProductsID] 		= 	PC19.[ProductsID]
						AND	PROD19.[EmployerKey]  		= 	'19'
				INNER JOIN camOptions AS OPT19	
					ON 	OPT19.[EmployersID] 			= 	PC19.[EmployersID]
						AND	OPT19.[ProductsID] 			= 	PC19.[ProductsID]
						AND	OPT19.[OptionsID]			=	PC19.[OptionsID]
						AND	OPT19.[EmployerKey]  		= 	'1'
		WHERE	DO.[mapJobsID] = @intJobsID

/** Dependent Care
CoverageEndDate for BAFF Product 20, if applicable **/

		UPDATE	DO
		SET		[DependentCareTerminationDate] 			= 	PC20.[CoverageEndDate],
				[DependentCareElectionAmount]			=	PC20.[GoalAmount]
		FROM	DataOutAllianceCareC02FSADetail DO
				INNER JOIN Persons50 P
					ON P.[mapJobsID] 					= 	DO.[mapJobsID]
						AND P.[PersonsID] 					= 	DO.[PersonsID]
				INNER JOIN PersonCoverage50 AS PC20	
					ON	DO.mapJobsID 					= 	PC20.mapJobsID
						AND	DO.mapEmployersID 			= 	PC20.EmployersID
						AND DO.PersonsID 				= 	PC20.PersonsID
				INNER JOIN camProducts AS PROD20	
					ON 	PROD20.[EmployersID] 			= 	PC20.[EmployersID]
						AND	PROD20.[ProductsID] 		= 	PC20.[ProductsID]
						AND	PROD20.[EmployerKey]  		= 	'20'
				INNER JOIN camOptions AS OPT20	
					ON 	OPT20.[EmployersID] 			= 	PC20.[EmployersID]
						AND	OPT20.[ProductsID] 			= 	PC20.[ProductsID]
						AND	OPT20.[OptionsID]			=	PC20.[OptionsID]
						AND	OPT20.[EmployerKey]  		= 	'1'
		WHERE	DO.[mapJobsID] = @intJobsID
		
/** Health Care Election Effective Date **/
		UPDATE	DO
		SET		[HealthCareElectionEffectiveDate] 		= 	dbo.mapMaxDate(PC.CoverageBeginDate, PC.CoverageChangeDate)
		FROM	DataOutAllianceCareC02FSADetail DO
				INNER JOIN PersonCoverage50 AS PC	
					ON	DO.mapJobsID 					= 	PC.mapJobsID
						AND	DO.mapEmployersID 			= 	PC.EmployersID
						AND DO.PersonsID 				= 	PC.PersonsID
				INNER JOIN camProducts AS PROD	
					ON 	PROD.[EmployersID] 				= 	PC.[EmployersID]
						AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
						AND	PROD.[EmployerKey]  		= 	'19'
				INNER JOIN camOptions AS OPT	
					ON 	OPT.[EmployersID] 				= 	PC.[EmployersID]
						AND	OPT.[ProductsID] 			= 	PC.[ProductsID]
						AND	OPT.[OptionsID]				=	PC.[OptionsID]
						AND	OPT.[EmployerKey]  			= 	'1'
		WHERE	DO.[mapJobsID] = @intJobsID

/** Dependent Care Election Effective Date **/
		UPDATE	DO
		SET		[DependentCareElectionEffectiveDate] 	= 	dbo.mapMaxDate(PC.CoverageBeginDate, PC.CoverageChangeDate)
		FROM	DataOutAllianceCareC02FSADetail DO
				INNER JOIN PersonCoverage50 AS PC	
					ON	DO.mapJobsID 					= 	PC.mapJobsID
						AND	DO.mapEmployersID 			= 	PC.EmployersID
						AND DO.PersonsID 				= 	PC.PersonsID
				INNER JOIN camProducts AS PROD	
					ON 	PROD.[EmployersID] 				= 	PC.[EmployersID]
						AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
						AND	PROD.[EmployerKey]  		= 	'20'
				INNER JOIN camOptions AS OPT	
					ON 	OPT.[EmployersID] 				= 	PC.[EmployersID]
						AND	OPT.[ProductsID] 			= 	PC.[ProductsID]
						AND	OPT.[OptionsID]				=	PC.[OptionsID]
						AND	OPT.[EmployerKey]  			= 	'1'
		WHERE	DO.[mapJobsID] = @intJobsID

/** Remove Decimal Place from Goal/Election **/
		UPDATE	DO
		SET		[HealthCareElectionAmount] 		=	REPLACE([HealthCareElectionAmount],'.',''),
				[DependentCareElectionAmount]	=	REPLACE([DependentCareElectionAmount],'.','')
		FROM	DataOutAllianceCareC02FSADetail DO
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
BUSINESS RULE
*************************************************************************/

SET @varLogMsg = 'Business Rules'

EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutAllianceCareC02FSADetail', 'SSN', '-', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutAllianceCareC02FSADetail', 'EmployeeZip', '-0000', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutAllianceCareC02FSADetail', 'EmployeeZip', '-', '', 0

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutAllianceCareC02FSADetail', 'DateofBirth', 112, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutAllianceCareC02FSADetail', 'PlanEffectiveDate', 112, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutAllianceCareC02FSADetail', 'EnrollmentDate', 112, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutAllianceCareC02FSADetail', 'HealthCareTerminationDate', 112, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutAllianceCareC02FSADetail', 'HealthCareElectionEffectiveDate', 112, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutAllianceCareC02FSADetail', 'DependentCareTerminationDate', 112, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutAllianceCareC02FSADetail', 'DependentCareElectionEffectiveDate', 112, 	0

EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutAllianceCareC02FSADetail', 'ContributionAmount1', '.', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutAllianceCareC02FSADetail', 'ContributionAmount2', '.', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutAllianceCareC02FSADetail', 'HealthCareElectionAmount', '.', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutAllianceCareC02FSADetail', 'DependentCareElectionAmount', '.', '', 0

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
									@varTableName			= 'DataOutAllianceCareC02FSADetail',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'HealthCareTerminationDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '19',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 112


		/**********************************************************************************************	
				Update Demographic Information from Campus for Records added back
				from the Archive data table.
		**********************************************************************************************/
		
		/*
		
		
		UPDATE	DO
		SET		[LastName] = P.[LastName],
				[FirstName] = P.[FirstName]
				.
				.
				.
		FROM	DataOutXXX DO
				INNER JOIN Persons P
					ON P.[mapJobsID] = DO.[mapJobsID]
					ON P.[PersonsID] = DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		
		
		
		*/
		
		
		/**********************************************************************************************	
				Send Terms once
		**********************************************************************************************/
			
		
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutAllianceCareC02FSADetail',
									@vcColumnName	= 'HealthCareTerminationDate',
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
	Date Formatting for Terms added back (if needed) and Amounts
*************************************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutAllianceCareC02FSADetail', 'HealthCareTerminationDate',				999, 	0

EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutAllianceCareC02FSADetail', 'ContributionAmount1', '.', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutAllianceCareC02FSADetail', 'ContributionAmount2', '.', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutAllianceCareC02FSADetail', 'HealthCareElectionAmount', '.', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutAllianceCareC02FSADetail', 'DependentCareElectionAmount', '.', '', 0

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

SET @varLogMsg = 'HEADER / TRAILER'	

--Purge the data for the load
DELETE
FROM	DataOutAllianceCareC02FSAHeader
WHERE	mapJobsID = @intJobsID


/************************************************************
--Insert the PERSON Data into  -- DataOutAllianceCareC02FSAHeader --
************************************************************/
INSERT	INTO DataOutAllianceCareC02FSAHeader(
		mapEmployersID,
		mapJobsID,
		mapFileLoadLogID,
--		RecordID,
--		PersonsID,
--		SubscriberMapperID,
--		IsSubscriber,
--		PersonsMapperID,
--		DependentsMapperID,
--		MapperID,
		Filler1,
		MasterLayout,
		SystemName,
		SystemNumber,
		ClientCode,
		VersionNumber,
		EffectiveDate,
		CustomerSpecificID,
		CustomerName,
		Cycle,
		PolicyNumber,
		TypeOfFeed,
		MultiCoverageDataIndicator,
		Filler2
--		ProductBAFFCode,
--		OptionBAFFCode,
--		CoverageLevelBAFFCode,
--		AdditionalInformation,
--		CampusProductsID,
--		CampusOptionsID,
--		CampuseeCoverageLevelsID,
--		ProcessOrder,
--		IncludeInFile,
--		ArchiveData,
--		ErrorFlag,
--		ActionFlag
		)
		(
		SELECT DISTINCT
				@intEmployersID,                                               	-- [mapEmployersID]
				@intJobsID,                                                    	-- [mapJobsID]
				@intLogLoadID,                                             		-- [mapFileLoadLogID]
				'0000000000000000000',											--Filler1
				'6',															--MasterLayout,
				'FSA',															--SystemName,
				'5426',															--SystemNumber,
				'MOBMED01',														--ClientCode,
				'001',															--VersionNumber,
				CONVERT(varchar, GETDATE(),112),								--EffectiveDate,
				'709074111',													--CustomerSpecificID,
				'Alliance Care',												--CustomerName,
				'B01',															--Cycle,
				'709074',														--PolicyNumber,
				'PROD',															--TypeOfFeed,
				' ',															--MultiCoverageDataIndicator,
				''																--Filler2,
																				--ProductBAFFCode,
																				--OptionBAFFCode,
																				--CoverageLevelBAFFCode,
																				--AdditionalInformation,
																				--CampusProductsID,
																				--CampusOptionsID,
																				--CampuseeCoverageLevelsID,
																				--ProcessOrder,
																				--IncludeInFile,
																				--ArchiveData,
																				--ErrorFlag,
																				--ActionFlag
		)
		

IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END

/*****************************************************************************
		Increment Cycle indicator each time the job is run.
*****************************************************************************/
		UPDATE DO
		SET cycle = 'B' + 
		CASE WHEN (CONVERT(int, SUBSTRING(Cycle,2,2)+1) < 10) 
			THEN '0' +  CONVERT(varchar, (CONVERT(int, SUBSTRING(Cycle,2,2)+1))) 
		ELSE '' +  CONVERT(varchar, (CONVERT(int, SUBSTRING(Cycle,2,2)+1))) 
		END
		FROM DataOutAllianceCareC02FSAHeader DO
		WHERE	DO.[mapJobsID] = @intJobsID


--EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutAllianceCareC02FSAHeader', 'EffectiveDate', 112, 	0

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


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
