CREATE PROCEDURE stage.sp_dp_Interface_BAFF_Standard
	(
		@intEmployersID 	as int, 
		@intJobsID 			as int,
		@intLogLoadID 		as int,
		@intTestMode 		as int,
		@intAuditMode 		as int,
		@intTrackChanges 	as int,
		@intNextYearMode 	as int,
		@intJobType   		as int
	)

AS

/******************************************************************
Purpose :	This Proc will do a standard BAFF Pull

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins		04/05/2006	

History:	Richard W Collins		04/05/2006	Created per TD #922 to be called from DP.NET
												- Added parameters now passed in from DP.NET
												- Removed Link Server, Job Prefs, LoadLogID, camTables and xxxCampus Table stored procedure calls
												- Centralized all BAFF Pulls using this stored procedure and calling BAFF specific logic in code sections
			
			Richard W Collins		08/01/2006	TD #922 (BAEDI)
												- Added feature to set sp_JobLogic = -1 to halt execution for debugging
													
			Thuy Bui				08/02/2006	TD #1530
												Precept P01 - Global Issue - Terms not dropping after the end of the plan year/beginning of next plan year
												
			Richard W Collins		02/09/2007	TD #2077 (BAEDI) and ITG #48162
												Precept P01 - Global Issue - Error Out Hidden Spouse Dependents
												in Campus from the BAFF Pull.
											
			Bobby VIall				08/24/2007	TD #2472 (BAEDI)
												Precept BAFF - Global Issue - Error Out Dependents with IsBeneficiary = 0
												
			Gopala					09/10/2007	TD #2500 (BAEDI)
												Precept BAFF - Global Issue - Error Out All Dependents 
												when Registry key 'BAFF_ErrorHiddenDependents = 1' and
												HideUnhideFlag = 1
			Anthony Bowman			04/09/2008	TD #2937 (BAEDI)
												Correct Error with file Including dependents 
												when HideUnHideFlag = 1

												
												
Notes:		

Sample:
			DECLARE @intEmployersID 		int
			DECLARE @intJobsID				int
			DECLARE @intLogLoadID 			int
			DECLARE @intTestMode 			int
			DECLARE @intTrackChanges    	int
			DECLARE @intAuditMode 			int
			DECLARE	@intNextYearMode  		int
			DECLARE @intJobType 			int


			SET 	@intEmployersID 	= xx
			SET 	@intJobsID 			= xxx
			SET 	@intLogLoadID 		= -1
			SET 	@intTestMode 		= 1
			SET 	@intTrackChanges 	= 1
			SET 	@intAuditMode 		= 1
			SET 	@intNextYearMode 	= 0	
			SET 	@intJobType 		= 155

EXEC sp_dp_Interface_BAFF_Standard	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, @intAuditMode, @intTrackChanges, @intNextYearMode,  @intJobType
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE	@varLog					varchar(255)
DECLARE @varParamList			varchar(255)
DECLARE @varInterfaceSPName		varchar(50)

/*
	DECLARE @intEmployersID 		int
	DECLARE @intJobsID				int
	DECLARE @intLogLoadID 			int
	DECLARE @intTestMode 			int
	DECLARE @intTrackChanges    	int
	DECLARE @intAuditMode 			int
	DECLARE	@intNextYearMode  		int
	DECLARE @intJobType 			int

	SET 	@intEmployersID 	= xx
	SET 	@intJobsID 			= xxx
	SET 	@intLogLoadID 		= -1
	SET 	@intTestMode 		= 1
	SET 	@intTrackChanges 	= 1
	SET 	@intAuditMode 		= 1
	SET 	@intNextYearMode 	= 0	
	SET 	@intJobType 		= 155
*/

SET NOCOUNT ON

SET @varInterfaceSPName = 'sp_dp_Interface_BAFF_Standard'

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'StepCount to Zero', 0, 0


/*************************************************************************
CLEAR MAP ERROR'S TABLE
Clear the mapErrors Table with the same JobsID
*************************************************************************/
DELETE 	mapErrors
WHERE 	mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Clear mapErrors Table'


/**********************************************************************************************************
							BAFF 4.0 SECTION
**********************************************************************************************************/
IF(@intJobType = 140)
	BEGIN
		SET @varLog = 'sp_dp_Interface_BAFF_Standard (4.0)'

		/*************************************************************************
			Move the Data from Campus to ...40 Tables
		*************************************************************************/
		--Move the Data from Campus to ...40 Tables
		EXEC sp_get_Mapper40_Tables			@intEmployersID,
										@intJobsID

		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 1400
				GOTO 	ERRORHANDLER
			END


		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varLog, 'Move data from xxxCampus tables to xxx40 Tables (PersonsCampus to Persons40)'


		/*************************************************************************
		CLIENT SPECIFIC TABLES
		Move the information to the CLIENT SPECIFIC TABLES
		*************************************************************************/
		EXEC sp_DATAOUT_BAFF_Standard_40	@intEmployersID, 
											@intJobsID,
											@intLogLoadID
		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 1401
				GOTO 	ERRORHANDLER
			END


		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varLog, 'Move data from xxxCampus and xxx40 Tables to DOBAFF'		


		/*************************************************************************
		CONVERSION
		*************************************************************************/
		exec sp_BAFF_Out_Conversion_Standard_40		@intEmployersID, 
													@intJobsID,
													@intLogLoadID
		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 1402
				GOTO 	ERRORHANDLER
			END


		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varLog, 'Convert CampusIDs to BAFF Codes in DOBAFF Tables'	


		/***********************************************************
		UPDATE THE TERMINATION RECORDS
		***********************************************************/
		IF @intTrackChanges = 1 
			exec sp_TrackChanges_BAFF_Coverage_Options_Standard	@intEmployersID, 
																@intJobsID, 
																@intTestMode, 
																@intLogLoadID

		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 1403
				GOTO 	ERRORHANDLER
			END


		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varLog, 'sp_TrackChanges_BAFF_Coverage_Options_Standard'	


		/*************************************************************************
		HEADER / TRAILER
		*************************************************************************/
		exec sp_BAFF_Update_Trailer_40	@intEmployersID, 
										@intJobsID, 
										@intLogLoadID

		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 1404
				GOTO 	ERRORHANDLER
			END


		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varLog, 'Update Header / Trailer 4.0'			
	END


/**********************************************************************************************************
							BAFF 4.5 SECTION
**********************************************************************************************************/
IF(@intJobType = 145)
	BEGIN
		SET @varLog = 'sp_dp_Interface_BAFF_Standard (4.5)'

		/*************************************************************************
			Move the Data from Campus to ...45 Tables
		*************************************************************************/
		--Move the Data from Campus to ...45 Tables
		EXEC sp_get_Mapper45_Tables		@intEmployersID,
										@intJobsID

		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 1450
				GOTO 	ERRORHANDLER
			END


		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varLog, 'Move data from xxxCampus tables to xxx45 Tables (PersonsCampus to Persons45)'


		/*************************************************************************
		CLIENT SPECIFIC TABLES
		Move the information to the CLIENT SPECIFIC TABLES
		*************************************************************************/
		EXEC sp_DATAOUT_BAFF_Standard_45	@intEmployersID, 
											@intJobsID,
											@intLogLoadID
		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 1451
				GOTO 	ERRORHANDLER
			END


		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varLog, 'Move data from xxxCampus and xxx45 Tables to DOBAFF'		


		/*************************************************************************
		CONVERSION
		*************************************************************************/
		exec sp_Conversion_BAFF_Out_45		@intEmployersID, 
											@intJobsID
		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 1452
				GOTO 	ERRORHANDLER
			END


		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varLog, 'Convert CampusIDs to BAFF Codes in DOBAFF Tables'	


		/***********************************************************
		UPDATE THE TERMINATION RECORDS
		***********************************************************/
		IF @intTrackChanges = 1 
			exec sp_TrackChanges_BAFF_Coverage_Options_Standard	@intEmployersID, 
																@intJobsID, 
																@intTestMode, 
																@intLogLoadID

		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 1453
				GOTO 	ERRORHANDLER
			END


		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varLog, 'sp_TrackChanges_BAFF_Coverage_Options_Standard'	


		/*************************************************************************
		HEADER / TRAILER
		*************************************************************************/
		exec sp_BAFF_Update_Trailer_45	@intEmployersID, 
										@intJobsID, 
										@intLogLoadID

		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 1454
				GOTO 	ERRORHANDLER
			END


		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varLog, 'Update Header / Trailer 4.5'			
	END


/**********************************************************************************************************
							BAFF 5.0 SECTION
**********************************************************************************************************/
IF(@intJobType = 150)
	BEGIN
		SET @varLog = 'sp_dp_Interface_BAFF_Standard (5.0)'

		/*************************************************************************
			Move the Data from Campus to ...50 Tables
		*************************************************************************/
		exec sp_get_Mapper50_Tables			@intEmployersID,
											@intJobsID

		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 1500
				GOTO 	ERRORHANDLER
			END


		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varLog, 'Move data from xxxCampus tables to xxx50 Tables (PersonsCampus to Persons50)'


		/*************************************************************************
		CLIENT SPECIFIC TABLES
		Move the information to the CLIENT SPECIFIC TABLES
		*************************************************************************/
		EXEC sp_DATAOUT_BAFF_Standard_50	@intEmployersID, 
											@intJobsID,
											@intLogLoadID
		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 1501
				GOTO 	ERRORHANDLER
			END


		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varLog, 'Move data from xxxCampus and xxx50 Tables to DOBAFF'		

		
		/*************************************************************************
		CONVERSION
		*************************************************************************/
		EXEC sp_Conversion_BAFF_Out_50		@intEmployersID, 
											@intJobsID
		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 1502
				GOTO 	ERRORHANDLER
			END


		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varLog, 'Convert CampusIDs to BAFF Codes in DOBAFF Tables'	

		
		/***********************************************************
		UPDATE THE TERMINATION RECORDS
		***********************************************************/
		IF @intTrackChanges = 1 
			exec sp_TrackChanges_BAFF_Coverage_Options_Standard	@intEmployersID, 
																@intJobsID, 
																@intTestMode, 
																@intLogLoadID

		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 1503
				GOTO 	ERRORHANDLER
			END


		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varLog, 'sp_TrackChanges_BAFF_Coverage_Options_Standard'	

		
		/*************************************************************************
		HEADER / TRAILER
		*************************************************************************/
		EXEC sp_BAFF_Update_Trailer_50	@intEmployersID, 
										@intJobsID, 
										@intLogLoadID

		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 1504
				GOTO 	ERRORHANDLER
			END


		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varLog, 'Update Header / Trailer 5.0'			
	END


/**********************************************************************************************************
							BAFF 5.5 SECTION
**********************************************************************************************************/
IF(@intJobType = 155)
	BEGIN
		SET @varLog = 'sp_dp_Interface_BAFF_Standard (5.5)'

		/*************************************************************************
		CAMPUS V2 Tables
		Get the Information into the Person, PersonCoverage...Tables 
		Move the information to tables that we have the interface built for
		*************************************************************************/
		EXEC sp_dt_Out_MapperCampusToMapper55	@intEmployersID,
												@intJobsID,
												@intPersons 						= 1,
												@intPersonCoverage 					= 1,
												@intDependents 						= 1,
												@intDependentCoverage 				= 1,
												@intBeneficiaryCoveragePercents 	= 1,
												@intPendingPersonCoverage 			= 1,
												@intPersonDependentCobraCoverage	= 1

		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 1550
				GOTO 	ERRORHANDLER
			END


		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varLog, 'Move data from xxxCampus tables to xxx50 Tables (PersonsCampus to Persons50)'

		
		/*************************************************************************
		CLIENT SPECIFIC TABLES
		Move the information to the CLIENT SPECIFIC TABLES
		*************************************************************************/
		EXEC sp_DATAOUT_BAFF_Standard_55		@intEmployersID, 
												@intJobsID,
												@intLogLoadID
		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 1551
				GOTO 	ERRORHANDLER
			END


		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varLog, 'Move data from xxxCampus and xxx50 Tables to DOBAFF'	

		
		/*************************************************************************
		CONVERSION
		*************************************************************************/
		EXEC sp_Conversion_BAFF_Out			@intEmployersID, 
											@intJobsID
		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 1552
				GOTO 	ERRORHANDLER
			END


		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varLog, 'Convert CampusIDs to BAFF Codes in DOBAFF Tables'	

		
		/***********************************************************
		UPDATE THE TERMINATION RECORDS
		***********************************************************/
		IF @intTrackChanges = 1 
			exec sp_TrackChanges_BAFF_Coverage_Options_Standard		@intEmployersID, 
																	@intJobsID, 
																	@intTestMode, 
																	@intLogLoadID

		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 1553
				GOTO 	ERRORHANDLER
			END


		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varLog, 'sp_TrackChanges_BAFF_Coverage_Options_Standard'	

		
		/*************************************************************************
		HEADER / TRAILER
		*************************************************************************/
		EXEC sp_BAFF_Update_Trailer_50	@intEmployersID, 
										@intJobsID, 
										@intLogLoadID

		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 1554
				GOTO 	ERRORHANDLER
			END


		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varLog, 'Update Header / Trailer 5.0'		
	END


/**********************************************************************************************************
							BAFF 6.6 SECTION
**********************************************************************************************************/
IF(@intJobType = 166)
	BEGIN
		SET @varLog = 'sp_dp_Interface_BAFF_Standard (6.6)'

		/*************************************************************************
		CAMPUS V2 Tables
		Get the Information into the Person, PersonCoverage...Tables 
		Move the information to tables that we have the interface built for
		*************************************************************************/
		EXEC sp_dt_Out_MapperCampusToMapper66	@intEmployersID,
												@intJobsID,
												@intPersons 						= 1,
												@intPersonCoverage 					= 1,
												@intDependents 						= 1,
												@intDependentCoverage 				= 1,
												@intBeneficiaryCoveragePercents 	= 1,
												@intPendingPersonCoverage 			= 1,
												@intPersonDependentCobraCoverage	= 1

		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 1660
				GOTO 	ERRORHANDLER
			END


		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varLog, 'Move data from xxxCampus tables to xxx50 Tables (PersonsCampus to Persons50)'

		
		/*************************************************************************
		CLIENT SPECIFIC TABLES
		Move the information to the CLIENT SPECIFIC TABLES
		*************************************************************************/
		EXEC sp_DATAOUT_BAFF_Standard_66		@intEmployersID, 
												@intJobsID,
												@intLogLoadID
		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 1661
				GOTO 	ERRORHANDLER
			END


		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varLog, 'Move data from xxxCampus and xxx50 Tables to DOBAFF'	

		
		/*************************************************************************
		CONVERSION
		*************************************************************************/
		EXEC sp_Conversion_BAFF_Out_66		@intEmployersID, 
											@intJobsID
		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 1662
				GOTO 	ERRORHANDLER
			END


		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varLog, 'Convert CampusIDs to BAFF Codes in DOBAFF Tables'	

		
		/***********************************************************
		UPDATE THE TERMINATION RECORDS
		***********************************************************/
		IF @intTrackChanges = 1 
			exec sp_TrackChanges_BAFF_Coverage_Options_Standard_66		@intEmployersID, 
																		@intJobsID, 
																		@intTestMode, 
																		@intLogLoadID

		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 1663
				GOTO 	ERRORHANDLER
			END


		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varLog, 'sp_TrackChanges_BAFF_Coverage_Options_Standard'	

		
		/*************************************************************************
		HEADER / TRAILER
		*************************************************************************/
		EXEC sp_BAFF_Update_Trailer_66	@intEmployersID, 
										@intJobsID, 
										@intLogLoadID

		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 1664
				GOTO 	ERRORHANDLER
			END


		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varLog, 'Update Header / Trailer 6.6'		
	END


/*************************************************************************
	Execute Job Specific Logic - if any
	Parameter List = @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, @intAuditMode, @intTrackChanges
*************************************************************************/
SET @varParamList = ' ' + CAST(@intEmployersID as varchar) + ', ' + CAST(@intJobsID as varchar) + ', ' + CAST(@intLogLoadID as varchar) + ', ' + CAST(@intTestMode as varchar) + ', ' + CAST(@intAuditMode as varchar) + ', ' + CAST(@intTrackChanges as varchar)

SET  @varLog = 'Parameter list for sp_JobLogic :' + @varParamList

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, @varLog 		

EXEC sp_br_ExecuteJobLogic 		@intEmployersID, 
								@intJobsID, 
								'sp_JobLogic',  	
								@varParamList,
								@intError OUTPUT
								
IF @@ERROR != 0 
	BEGIN
		SET @intError = 10
		GOTO ERRORHANDLER
	END		
	

IF(@intError = -1)
	BEGIN
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'DEBUG HALT prior to execution of JobLogic', 0, 0
		
		RAISERROR('DEBUG HALT prior to execution of JobLogic', 16, 1)
		RETURN
	END	
								
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Completed Job Logic Stored Procedure'


/*************************************************************************
	TerminationWithinPlanYear
	Only send termination record w/in a plan year
*************************************************************************/
/*************************************************************************
	Get Job Registry Key Value
*************************************************************************/
DECLARE	@vcRegValue		varchar(255)

EXEC	sp_mapGetDBRegValue @intEmployersID, 
							@intJobsID, 
							'TerminationWithinPlanYear',
							@vcRegValue OUTPUT

IF ISNULL(@vcRegValue, '') = '1'
	BEGIN
		SET  @varLog = 'TerminationWithinPlanYear -- DataOutBAFFEmployeeCoverage'

		UPDATE	tn
		SET		[ErrorFlag] = 96
		FROM	DataOutBAFFEmployeeCoverage AS tn
				INNER JOIN camEmployers AS E	ON	E.[EmployerKey] 	=	CAST(tn.[mapEmployersID] AS varchar)
				INNER JOIN camProducts AS PROD	ON	PROD.[EmployersID]	=	E.[EmployersID]
												AND	PROD.[EmployerKey]	=	tn.[ProductsID]
												AND	(
														PROD.[ProductPlanStartDate] > tn.[CoverageEndDate] OR
														PROD.[ProductPlanEndDate] 	< tn.[CoverageEndDate] 
													)
		WHERE	tn.[mapJobsID] = @intJobsID

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, @varLog 		

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 20
				GOTO ERRORHANDLER
			END		


		SET  @varLog = 'TerminationWithinPlanYear -- DataOutBAFFEmployeeTerminationCoverage'

		UPDATE	tn
		SET		[ErrorFlag] = 96
		FROM	DataOutBAFFEmployeeTerminationCoverage AS tn
				INNER JOIN camEmployers AS E	ON	E.[EmployerKey] 	=	CAST(tn.[mapEmployersID] AS varchar)
				INNER JOIN camProducts AS PROD	ON	PROD.[EmployersID]	=	E.[EmployersID]
												AND	PROD.[EmployerKey]	=	tn.[ProductsID]
												AND	(
														PROD.[ProductPlanStartDate] > tn.[CoverageEndDate] OR
														PROD.[ProductPlanEndDate] 	< tn.[CoverageEndDate] 
													)
		WHERE	tn.[mapJobsID] = @intJobsID

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, @varLog 		

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 20
				GOTO ERRORHANDLER
			END		


		SET  @varLog = 'TerminationWithinPlanYear -- DataOutBAFFEmployeePendingCoverage'

		UPDATE	tn
		SET		[ErrorFlag] = 96
		FROM	DataOutBAFFEmployeePendingCoverage AS tn
				INNER JOIN camEmployers AS E	ON	E.[EmployerKey] 	=	CAST(tn.[mapEmployersID] AS varchar)
				INNER JOIN camProducts AS PROD	ON	PROD.[EmployersID]	=	E.[EmployersID]
												AND	PROD.[EmployerKey]	=	tn.[ProductsID]
												AND	(
														PROD.[ProductPlanStartDate] > tn.[CoverageEndDate] OR
														PROD.[ProductPlanEndDate] 	< tn.[CoverageEndDate] 
													)
		WHERE	tn.[mapJobsID] = @intJobsID

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, @varLog 		

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 20
				GOTO ERRORHANDLER
			END		


		SET  @varLog = 'TerminationWithinPlanYear -- DataOutBAFFDependentCoverage'

		UPDATE	tn
		SET		[ErrorFlag] = 96
		FROM	DataOutBAFFDependentCoverage AS tn
				INNER JOIN camEmployers AS E					ON	E.[EmployerKey] 	=	CAST(tn.[mapEmployersID] AS varchar)
				INNER JOIN camProducts AS PROD					ON	PROD.[EmployersID]	=	E.[EmployersID]
																AND	PROD.[EmployerKey]	=	tn.[ProductsID]
																AND	(
																		PROD.[ProductPlanStartDate] > tn.[CoverageEndDate] OR
																		PROD.[ProductPlanEndDate] 	< tn.[CoverageEndDate] 
																	)
		WHERE	tn.[mapJobsID] = @intJobsID

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, @varLog 		

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 20
				GOTO ERRORHANDLER
			END		


		SET  @varLog = 'TerminationWithinPlanYear -- DataOutBAFFDependentTerminationCoverage'

		UPDATE	tn
		SET		[ErrorFlag] = 96
		FROM	DataOutBAFFDependentTerminationCoverage AS tn
				INNER JOIN camEmployers AS E					ON	E.[EmployerKey] 	=	CAST(tn.[mapEmployersID] AS varchar)
				INNER JOIN camProducts AS PROD					ON	PROD.[EmployersID]	=	E.[EmployersID]
																AND	PROD.[EmployerKey]	=	tn.[ProductsID]
																AND	(
																		PROD.[ProductPlanStartDate] > tn.[CoverageEndDate] OR
																		PROD.[ProductPlanEndDate] 	< tn.[CoverageEndDate] 
																	)
		WHERE	tn.[mapJobsID] = @intJobsID

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, @varLog 		

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 20
				GOTO ERRORHANDLER
			END		
	END
	

/*************************************************************************
	TerminationWithinAYear
	Only send termination record w/in a year from termination date
*************************************************************************/
/*************************************************************************
	Get Job Registry Key Value
*************************************************************************/
EXEC	sp_mapGetDBRegValue @intEmployersID, 
							@intJobsID, 
							'TerminationWithinAYear',
							@vcRegValue OUTPUT
							
IF ISNULL(@vcRegValue, '') = '1'
	BEGIN
		DECLARE	@iDaysInAYear	int

		SET @iDaysInAYear = 365

		IF YEAR(GETDATE()) % 4 = 0 AND
			YEAR(GETDATE()) % 400 = 0 
			SET @iDaysInAYear = 366

		SET  @varLog = 'TerminationWithinAYear -- DataOutBAFFEmployees'

		UPDATE	tn
		SET		[ErrorFlag] = 95
		FROM	DataOutBAFFEmployees AS tn
		WHERE	tn.[mapJobsID] = @intJobsID
		AND		DATEDIFF(dd, CAST(tn.[TerminationDate] AS datetime), GETDATE()) > @iDaysInAYear

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, @varLog 		

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 20
				GOTO ERRORHANDLER
			END		


		SET  @varLog = 'TerminationWithinAYear -- DataOutBAFFEmployeeCoverage'

		UPDATE	tn
		SET		[ErrorFlag] = 95
		FROM	DataOutBAFFEmployeeCoverage AS tn
				INNER JOIN DataOutBAFFEmployees AS E	ON	E.[mapJobsID]	=	tn.[mapJobsID]
														AND	E.[SSN]			=	tn.[SSN]
														AND	DATEDIFF(dd, CAST(E.[TerminationDate] AS datetime), GETDATE()) > @iDaysInAYear
		WHERE	tn.[mapJobsID] = @intJobsID

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, @varLog 		

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 20
				GOTO ERRORHANDLER
			END		


		SET  @varLog = 'TerminationWithinAYear -- DataOutBAFFEmployeeTerminationCoverage'

		UPDATE	tn
		SET		[ErrorFlag] = 95
		FROM	DataOutBAFFEmployeeTerminationCoverage AS tn
				INNER JOIN DataOutBAFFEmployees AS E	ON	E.[mapJobsID]	=	tn.[mapJobsID]
														AND	E.[SSN]			=	tn.[SSN]
														AND	DATEDIFF(dd, CAST(E.[TerminationDate] AS datetime), GETDATE()) > @iDaysInAYear
		WHERE	tn.[mapJobsID] = @intJobsID

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, @varLog 		

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 20
				GOTO ERRORHANDLER
			END		


		SET  @varLog = 'TerminationWithinAYear -- DataOutBAFFEmployeePendingCoverage'

		UPDATE	tn
		SET		[ErrorFlag] = 95
		FROM	DataOutBAFFEmployeePendingCoverage AS tn
				INNER JOIN DataOutBAFFEmployees AS E	ON	E.[mapJobsID]	=	tn.[mapJobsID]
														AND	E.[SSN]			=	tn.[SSN]
														AND	DATEDIFF(dd, CAST(E.[TerminationDate] AS datetime), GETDATE()) > @iDaysInAYear
		WHERE	tn.[mapJobsID] = @intJobsID

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, @varLog 		

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 20
				GOTO ERRORHANDLER
			END		


		SET  @varLog = 'TerminationWithinAYear -- DataOutBAFFCOBCoverage'

		UPDATE	tn
		SET		[ErrorFlag] = 95
		FROM	DataOutBAFFCOBCoverage AS tn
				INNER JOIN DataOutBAFFEmployees AS E	ON	E.[mapJobsID]	=	tn.[mapJobsID]
														AND	E.[SSN]			=	tn.[SSN]
														AND	DATEDIFF(dd, CAST(E.[TerminationDate] AS datetime), GETDATE()) > @iDaysInAYear
		WHERE	tn.[mapJobsID] = @intJobsID

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, @varLog 		

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 20
				GOTO ERRORHANDLER
			END		


		SET  @varLog = 'TerminationWithinAYear -- DataOutBAFFCOBCoverageAssignment'

		UPDATE	tn
		SET		[ErrorFlag] = 95
		FROM	DataOutBAFFCOBCoverageAssignment AS tn
				INNER JOIN DataOutBAFFEmployees AS E	ON	E.[mapJobsID]	=	tn.[mapJobsID]
														AND	E.[SSN]			=	tn.[SSN]
														AND	DATEDIFF(dd, CAST(E.[TerminationDate] AS datetime), GETDATE()) > @iDaysInAYear
		WHERE	tn.[mapJobsID] = @intJobsID

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, @varLog 		

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 20
				GOTO ERRORHANDLER
			END		


		SET  @varLog = 'TerminationWithinAYear -- DataOutBAFFSalaryIllustration'

		UPDATE	tn
		SET		[ErrorFlag] = 95
		FROM	DataOutBAFFSalaryIllustration AS tn
				INNER JOIN DataOutBAFFEmployees AS E	ON	E.[mapJobsID]	=	tn.[mapJobsID]
														AND	E.[SSN]			=	tn.[SSN]
														AND	DATEDIFF(dd, CAST(E.[TerminationDate] AS datetime), GETDATE()) > @iDaysInAYear
		WHERE	tn.[mapJobsID] = @intJobsID

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, @varLog 		

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 20
				GOTO ERRORHANDLER
			END		


		SET  @varLog = 'TerminationWithinAYear -- DataOutBAFFNextYearSalaries'

		UPDATE	tn
		SET		[ErrorFlag] = 95
		FROM	DataOutBAFFNextYearSalaries AS tn
				INNER JOIN DataOutBAFFEmployees AS E	ON	E.[mapJobsID]	=	tn.[mapJobsID]
														AND	E.[SSN]			=	tn.[SSN]
														AND	DATEDIFF(dd, CAST(E.[TerminationDate] AS datetime), GETDATE()) > @iDaysInAYear
		WHERE	tn.[mapJobsID] = @intJobsID

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, @varLog 		

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 20
				GOTO ERRORHANDLER
			END		


		SET  @varLog = 'TerminationWithinAYear -- DataOutBAFFDependents'

		UPDATE	tn
		SET		[ErrorFlag] = 95
		FROM	DataOutBAFFDependents AS tn
				INNER JOIN DataOutBAFFEmployees AS E	ON	E.[mapJobsID]	=	tn.[mapJobsID]
														AND	E.[SSN]			=	tn.[EmployeeSSN]
														AND	DATEDIFF(dd, CAST(E.[TerminationDate] AS datetime), GETDATE()) > @iDaysInAYear
		WHERE	tn.[mapJobsID] = @intJobsID

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, @varLog 		

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 20
				GOTO ERRORHANDLER
			END		


		SET  @varLog = 'TerminationWithinAYear -- DataOutBAFFDependentCoverage'

		UPDATE	tn
		SET		[ErrorFlag] = 95
		FROM	DataOutBAFFDependentCoverage AS tn
				INNER JOIN DataOutBAFFDependents AS D	ON	D.[mapJobsID]		=	tn.[mapJobsID]
														AND	D.[DependentsID]	=	tn.[DependentsID]
				INNER JOIN DataOutBAFFEmployees AS E	ON	E.[mapJobsID]		=	D.[mapJobsID]
														AND	E.[SSN]				=	D.[EmployeeSSN]
														AND	DATEDIFF(dd, CAST(E.[TerminationDate] AS datetime), GETDATE()) > @iDaysInAYear
		WHERE	tn.[mapJobsID] = @intJobsID

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, @varLog 		

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 20
				GOTO ERRORHANDLER
			END		


		SET  @varLog = 'TerminationWithinAYear -- DataOutBAFFDependentTerminationCoverage'

		UPDATE	tn
		SET		[ErrorFlag] = 95
		FROM	DataOutBAFFDependentTerminationCoverage AS tn
				INNER JOIN DataOutBAFFDependents AS D	ON	D.[mapJobsID]		=	tn.[mapJobsID]
														AND	D.[DependentsID]	=	tn.[DependentsID]
				INNER JOIN DataOutBAFFEmployees AS E	ON	E.[mapJobsID]		=	D.[mapJobsID]
														AND	E.[SSN]				=	D.[EmployeeSSN]
														AND	DATEDIFF(dd, CAST(E.[TerminationDate] AS datetime), GETDATE()) > @iDaysInAYear
		WHERE	tn.[mapJobsID] = @intJobsID

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, @varLog 		

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 20
				GOTO ERRORHANDLER
			END		


		SET  @varLog = 'TerminationWithinAYear -- DataOutBAFFBeneficiaryCoveragePercents'

		UPDATE	tn
		SET		[ErrorFlag] = 95
		FROM	DataOutBAFFBeneficiaryCoveragePercents AS tn
				INNER JOIN DataOutBAFFDependents AS D	ON	D.[mapJobsID]		=	tn.[mapJobsID]
														AND	D.[DependentsID]	=	tn.[DependentsID]
				INNER JOIN DataOutBAFFEmployees AS E	ON	E.[mapJobsID]		=	D.[mapJobsID]
														AND	E.[SSN]				=	D.[EmployeeSSN]
														AND	DATEDIFF(dd, CAST(E.[TerminationDate] AS datetime), GETDATE()) > @iDaysInAYear
		WHERE	tn.[mapJobsID] = @intJobsID

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, @varLog 		

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 20
				GOTO ERRORHANDLER
			END		
	END


--	
/*************************************************************************
	BAFF_ErrorHiddenDependents
	Only send non-hidden spouse dependent records
*************************************************************************/
/*************************************************************************
	Get Job Registry Key Value
*************************************************************************/
EXEC	sp_mapGetDBRegValue @intEmployersID, 
							@intJobsID, 
							'BAFF_ErrorHiddenDependents',
							@vcRegValue OUTPUT
							
IF ISNULL(@vcRegValue, '') = '1'
BEGIN


		SET  @varLog = 'BAFF_ErrorHiddenDependents -- DataOutBAFFDependents Dep 50'

		UPDATE	tn
		SET		[ErrorFlag] = 96
		FROM	DataOutBAFFDependents AS tn
				INNER JOIN Dependents50 D
					ON 	D.[mapJobsID] = tn.[mapJobsID]
					AND D.[DependentsID] = tn.[DependentsID]
		WHERE	tn.[mapJobsID] = @intJobsID
		AND		tn.[ErrorFlag] IS NULL
		AND		D.[HideUnhideFlag] = 1
--		AND		D.[eeDependentRelationID] in (2,8)
		

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, @varLog 		

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 20
				GOTO ERRORHANDLER
			END		
	
	/*************************************************************************
	TD #2937
		Correct Error with file Including dependents 
		when HideUnHideFlag is set to 1
	*************************************************************************/
		SET  @varLog = 'BAFF_ErrorHiddenDependents -- DataOutBAFFDependents Dep 66'  
		  
		UPDATE tn  
		SET  [ErrorFlag] = 96  
		FROM DataOutBAFFDependents AS tn  
			 INNER JOIN Dependents66 D  
				 ON  D.[mapJobsID] = tn.[mapJobsID]  
				 AND D.[DependentsID] = tn.[DependentsID]  
		WHERE tn.[mapJobsID] = @intJobsID  
		AND  tn.[ErrorFlag] IS NULL  
		AND  D.[HideUnhideFlag] = 1  
		--  AND  D.[eeDependentRelationID] in (2,8)  
		    
		  
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, @varLog     
		  
		IF @@ERROR != 0   
			BEGIN  
				SET @intError = 20  
				GOTO ERRORHANDLER  
		    END    		
			
			
		SET  @varLog = 'BAFF_ErrorHiddenDependents -- DataOutBAFFDependentCoverage'
			
		UPDATE	tn
		SET		[ErrorFlag] = D.[ErrorFlag]
		FROM	DataOutBAFFDependentCoverage AS tn
				INNER JOIN DataOutBAFFDependents AS D	ON	D.[mapJobsID]		=	tn.[mapJobsID]
														AND	D.[DependentsID]	=	tn.[DependentsID]
		WHERE	tn.[mapJobsID] = @intJobsID
		AND		tn.[ErrorFlag] IS NULL
		AND		D.[ErrorFlag] = 96

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, @varLog 		

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 20
				GOTO ERRORHANDLER
			END		




		SET  @varLog = 'BAFF_ErrorHiddenDependents -- DataOutBAFFDependentTerminationCoverage'

		UPDATE	tn
		SET		[ErrorFlag] = D.[ErrorFlag]
		FROM	DataOutBAFFDependentTerminationCoverage AS tn
				INNER JOIN DataOutBAFFDependents AS D	ON	D.[mapJobsID]		=	tn.[mapJobsID]
														AND	D.[DependentsID]	=	tn.[DependentsID]
		WHERE	tn.[mapJobsID] = @intJobsID
		AND		tn.[ErrorFlag] IS NULL
		AND		D.[ErrorFlag] = 96

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, @varLog 		

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 20
				GOTO ERRORHANDLER
			END		




		SET  @varLog = 'BAFF_ErrorHiddenDependents -- DataOutBAFFBeneficiaryCoveragePercents'

		UPDATE	tn
		SET		[ErrorFlag] = D.[ErrorFlag]
		FROM	DataOutBAFFBeneficiaryCoveragePercents AS tn
				INNER JOIN DataOutBAFFDependents AS D	ON	D.[mapJobsID]		=	tn.[mapJobsID]
														AND	D.[DependentsID]	=	tn.[DependentsID]
		WHERE	tn.[mapJobsID] = @intJobsID
		AND		tn.[ErrorFlag] IS NULL
		AND		D.[ErrorFlag] = 96
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, @varLog 		

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 20
				GOTO ERRORHANDLER
			END			

END

/*************************************************************************
	TD #2472
		BAFF_ErrorIsBeneficiary0
		Only send dependent records with IsBeneficiary != 0
*************************************************************************/
/*************************************************************************
	Get Job Registry Key Value
*************************************************************************/
EXEC	sp_mapGetDBRegValue @intEmployersID, 
							@intJobsID, 
							'BAFF_ErrorIsBeneficiary0',
							@vcRegValue OUTPUT
							
IF ISNULL(@vcRegValue, '') = '1'
	BEGIN
	
		SET  @varLog = 'BAFF_ErrorIsBeneficiary0 -- DataOutBAFFDependents'

		UPDATE tn
		SET [ErrorFlag] = 97
		FROM DataOutBAFFDependents AS tn
		INNER JOIN Dependents50 D
			ON 	D.[mapJobsID] = tn.[mapJobsID]
			AND D.[DependentsID] = tn.[DependentsID]
		WHERE tn.[mapJobsID] = @intJobsID
			AND	tn.[ErrorFlag] IS NULL
			AND	D.[IsBeneficiary] = 0
		

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, @varLog 		

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 20
				GOTO ERRORHANDLER
			END
			
			
		SET  @varLog = 'BAFF_ErrorIsBeneficiary0 -- DataOutBAFFDependentCoverage'
			
		UPDATE tn
		SET	[ErrorFlag] = D.[ErrorFlag]
		FROM DataOutBAFFDependentCoverage AS tn
		INNER JOIN DataOutBAFFDependents AS D	
			ON	D.[mapJobsID] = tn.[mapJobsID]
			AND	D.[DependentsID] = tn.[DependentsID]
		WHERE tn.[mapJobsID] = @intJobsID
			AND	tn.[ErrorFlag] IS NULL
			AND	D.[ErrorFlag] = 97

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, @varLog 		

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 20
				GOTO ERRORHANDLER
			END
			

		SET  @varLog = 'BAFF_ErrorIsBeneficiary0 -- DataOutBAFFDependentTerminationCoverage'

		UPDATE tn
		SET	[ErrorFlag] = D.[ErrorFlag]
		FROM DataOutBAFFDependentTerminationCoverage AS tn
		INNER JOIN DataOutBAFFDependents AS D	
			ON	D.[mapJobsID]	= tn.[mapJobsID]
			AND	D.[DependentsID]= tn.[DependentsID]
		WHERE tn.[mapJobsID] = @intJobsID
			AND	tn.[ErrorFlag] IS NULL
			AND	D.[ErrorFlag] = 97

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, @varLog 		

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 20
				GOTO ERRORHANDLER
			END
			

		SET  @varLog = 'BAFF_ErrorIsBeneficiary0 -- DataOutBAFFBeneficiaryCoveragePercents'

		UPDATE tn
		SET	[ErrorFlag] = D.[ErrorFlag]
		FROM DataOutBAFFBeneficiaryCoveragePercents AS tn
		INNER JOIN DataOutBAFFDependents AS D	
			ON	D.[mapJobsID]	 = tn.[mapJobsID]
			AND	D.[DependentsID] = tn.[DependentsID]
		WHERE tn.[mapJobsID] = @intJobsID
			AND	tn.[ErrorFlag] IS NULL
			AND	D.[ErrorFlag] = 97
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, @varLog 		

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 20
				GOTO ERRORHANDLER
			END
			
	END


/*************************************************************************
	BUSINESS RULES
*************************************************************************/
--**** THIS MUST GO AFTER THE sp_br_ChangeDateFormat (If ZeroPad applies to Dates that will be changed, ZeroPad will screw up the dates royally :)
exec sp_br_ZeroPad	@intEmployersID, 
					@intJobsID
					
					
IF @@ERROR != 0 
	BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
	END
	
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Zero Pad'	


/*************************************************************************
	UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	
	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 3
		GOTO ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'UpdateLoadLogID'	
	

/*************************************************************************
	Update FileName for mapFileCreator and mapErrorReport if
	the StaticFileName and StaticErrorFileName keys are present
*************************************************************************/	
EXEC sp_br_UpdateJobFileName @intEmployersID, @intJobsID
	
IF @@ERROR != 0 
	BEGIN
		SET @intError = 4
		GOTO ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Update FileName'	


/*************************************************************************
	Conclude Job Logging to mapDataProcessorMonitor
*************************************************************************/
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varInterfaceSPName, 'Step Count END', 0, 0


RETURN


ERRORHANDLER:
	--Get the SP name
	SELECT	@varSPName = object_name(@@procid)

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 		THEN 'Error Deleting the Error Table'
			WHEN 2 		THEN 'Error performing Zero Pad'
			WHEN 3 		THEN 'Problem Updating the FileLoadLogID'
			WHEN 4 		THEN 'Problem Updating the FileName'
			WHEN 10	 	THEN 'Problem Executing sp_JobLogic stored procedure'
			WHEN 20 	THEN 'Problem with ' + @varLog

			WHEN 1400 	THEN 'Error BAFF 4.0 Moving data from xxxCampus to xxx50 Tables.'
			WHEN 1401 	THEN 'Error BAFF 4.0 Move data from xxxCampus and xxx50 Tables to DOBAFF'
			WHEN 1402 	THEN 'Error BAFF 4.0 Conversions'
			WHEN 1403 	THEN 'Error BAFF 4.0 Track Changes'
			WHEN 1404 	THEN 'Error BAFF 4.0 Update Trailer'
	
			WHEN 1450 	THEN 'Error BAFF 4.5 Moving data from xxxCampus to xxx50 Tables.'
			WHEN 1451 	THEN 'Error BAFF 4.5 Move data from xxxCampus and xxx50 Tables to DOBAFF'
			WHEN 1452 	THEN 'Error BAFF 4.5 Conversions'
			WHEN 1453 	THEN 'Error BAFF 4.5 Track Changes'
			WHEN 1454 	THEN 'Error BAFF 4.5 Update Trailer'
			
			WHEN 1500 	THEN 'Error BAFF 5.0 Moving data from xxxCampus to xxx50 Tables.'
			WHEN 1501 	THEN 'Error BAFF 5.0 Move data from xxxCampus and xxx50 Tables to DOBAFF'
			WHEN 1502 	THEN 'Error BAFF 5.0 Conversions'
			WHEN 1503 	THEN 'Error BAFF 5.0 Track Changes'
			WHEN 1504 	THEN 'Error BAFF 5.0 Update Trailer'
			
			WHEN 1550 	THEN 'Error BAFF 5.5 Moving data from xxxCampus to xxx50 Tables.'
			WHEN 1551 	THEN 'Error BAFF 5.5 Move data from xxxCampus and xxx50 Tables to DOBAFF'
			WHEN 1552 	THEN 'Error BAFF 5.5 Conversions'
			WHEN 1553 	THEN 'Error BAFF 5.5 Track Changes'
			WHEN 1554 	THEN 'Error BAFF 5.5 Update Trailer'
			
			WHEN 1660 	THEN 'Error BAFF 6.6 Moving data from xxxCampus to xxx50 Tables.'
			WHEN 1661 	THEN 'Error BAFF 6.6 Move data from xxxCampus and xxx50 Tables to DOBAFF'
			WHEN 1662 	THEN 'Error BAFF 6.6 Conversions'
			WHEN 1663 	THEN 'Error BAFF 6.6 Track Changes'
			WHEN 1664 	THEN 'Error BAFF 6.6 Update Trailer'
			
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
