CREATE PROCEDURE stage.sp_JobLogic_ARES_C10_Unum_STD_LTD_GroupLife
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
Purpose :	This Proc will run Job specific logic for the Proprietary data feed 
			from Unum STD, LTD and GroupLife to Merlin for Ares Corporation

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		03/03/2006		Created 	TD #1115 (BAEDI) and ITG #35524

History:	Richard W Collins		05/18/2006		Modified	TD #???
			* 	Converted to DP.NET


Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 72
SET		@intJobsID 			= 862
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_ARES_C10_Unum_STD_LTD_GroupLife]	@intEmployersID, 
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

	SET 	@intEmployersID		= 72
	SET		@intJobsID 			= 862
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_ARES_C10_Unum_STD_LTD_GroupLife'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1
							
SET @varLogMsg = 'Dynamic Mapping'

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
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID
								
	
SET @varLogMsg = 'Conversions'
							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
BUSINESS RULE
*************************************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC10UnumSTDLTDGroupLife', 'DOB',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC10UnumSTDLTDGroupLife', 'TermDate',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC10UnumSTDLTDGroupLife', 'DOH',	101

SET @varLogMsg = 'Business Rules'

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
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 1,
											@intAddBackChange	= 0


		SET @varLogMsg = 'sp_Change_Mark_New_Records'
											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

		
		
		/**********************************************************************************************	
						Update Records added back from Archive to have most recent Demographic
						data, salary and division.
		**********************************************************************************************/
		UPDATE		DO
		SET			FirstName	=	P.[FirstName],
					MiddleName	=	P.[MiddleName],
					LastName	=	P.[LastName],
					DOB			=	P.[DateOfBirth],
					Suffix		=	P.[NameSuffix],
					DOH			=	P.[AdjustedHireDate],
					Salary		=	PSV.[Salary1Value],
					Division	=	CASE WHEN EL.[EmployerKey] = '6'
										 THEN '0002'
										 ELSE '0001'
									END
		FROM		DataOutARESC10UnumSTDLTDGroupLife	DO
					INNER JOIN Persons50 AS P				
									ON	P.[mapJobsID]		=	DO.[mapJobsID]
									AND	P.[PersonsID]		=	DO.[PersonsID]
					INNER JOIN camEmployersLocation AS EL
									ON  EL.[EmployersID] = P.[EmployersID]
									AND EL.[EmployersLocationID] = P.[EmployersLocationID]										
					INNER JOIN PersonSalaryValue50 AS PSV
									ON	PSV.[mapJobsID]		=	P.[mapJobsID]
									AND	PSV.[EmployersID]	=	P.[EmployersID]
									AND	PSV.[PersonsID]		=	P.[PersonsID]
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			DO.[ActionFlag]	=	'T'




		/***********************************************************
			Determine the Termination Reason, if any
		***********************************************************/

		-- Case #1, Employee Terminated from Employment (PersonsStatus = 1) or Death (PersonStatus = 2)
		UPDATE		DO
		SET			[TermReason]	=	CASE 
											WHEN P.[eePersonStatusID] = 1 THEN 'TE'
											WHEN P.[eePersonStatusID] = 2 THEN 'DT'
										END								
		FROM		DataOutARESC10UnumSTDLTDGroupLife DO
						INNER JOIN	Persons50 AS P	
									ON		P.[mapJobsID]			=	DO.[mapJobsID]
									AND		P.[MapperID]			=	DO.[MapperID]
									AND		P.[eePersonStatusID]	in  (1, 2)	
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			DO.[ActionFlag] = 'T'


		-- Case #2, Class change from Eligible to Ineligible
		-- Additional Information is Dynamically mapped to eeClassID from Persons50

		UPDATE		DO
		SET			[TermReason]	=	'CT'
		FROM		DataOutARESC10UnumSTDLTDGroupLife DO
						INNER JOIN	ArchiveDataOutARESC10UnumSTDLTDGroupLife AS ADO
									ON		ADO.[mapJobsID]	=	DO.[mapJobsID]
									AND		ADO.[MapperID]	=	DO.[MapperID]
									AND		ADO.[AdditionalInformation]	IN	(1,4,5,6,7,8,9,10,11,63,64,65) -- Previous Eligible eeClassIDs
						INNER JOIN	Persons50 AS P	
									ON		P.[mapJobsID]	=	DO.[mapJobsID]
									AND		P.[MapperID]	=	DO.[MapperID]
									AND		P.[eeClassID]	=	3				-- Ineligible eeClassID
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			DO.[ActionFlag] = 'T'		


		/***********************************************************
			Termination Date
			Greatest of CoverageEndDates for products 5,6,13
		***********************************************************/	
		CREATE TABLE #tmpTermDate
		(
			PersonsID int,
			TermDate datetime
		)

		INSERT INTO #tmpTermDate
		SELECT DO.[PersonsID], Max(PC.[CoverageEndDate]) as MaxTermDate
		FROM	DataOutARESC10UnumSTDLTDGroupLife DO
						INNER JOIN	Persons50 AS P	
									ON		P.[mapJobsID]			=	DO.[mapJobsID]
									AND		P.[MapperID]			=	DO.[MapperID]
						INNER JOIN ConsolidatedPendingPersCoverage50 AS PC
									ON 		PC.[mapJobsID] 		=	P.[mapJobsID] 
									AND		PC.[EmployersID] 		=	P.[EmployersID]
									AND 	PC.[PersonsID] 		= 	P.[PersonsID]
						INNER JOIN camProducts AS PROD
									ON  	PROD.[EmployersID]		= 	PC.[EmployersID]
									AND 	PROD.[ProductsID] 		= 	PC.[ProductsID]
									AND		PROD.[EmployerKey]		in	('5','6','13')
						INNER JOIN camOptions AS OPT
									ON  	OPT.[EmployersID] 		= 	PC.[EmployersID]
									AND 	OPT.[ProductsID] 		= 	PC.[ProductsID]
									AND 	OPT.[OptionsID] 		= 	PC.[OptionsID]
									AND		OPT.[EmployerKey]		=	'1'
		WHERE	DO.[mapJobsID]	=	@intJobsID
		GROUP BY
				DO.[PersonsID]



		UPDATE		DO
		SET			[TermDate] =	t.TermDate
		FROM		DataOutARESC10UnumSTDLTDGroupLife DO
						INNER JOIN	#tmpTermDate AS t	
									ON		t.[PersonsID]			=	DO.[PersonsID]
		WHERE	DO.[mapJobsID]	=	@intJobsID
		AND		DO.[TermReason] IS NOT NULL
		AND		DO.[ActionFlag] = 'T'

		DROP TABLE #tmpTermDate		

		/**********************************************************************************************	
						Format records added back from Archive
		**********************************************************************************************/
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC10UnumSTDLTDGroupLife', 'DOH',	101
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC10UnumSTDLTDGroupLife', 'DOB',	101
		exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutARESC10UnumSTDLTDGroupLife', 'TermDate',	101

		/**********************************************************************************************	
		--				Do not send "New" terms
		**********************************************************************************************/
		UPDATE	DO
		SET		[ErrorFlag] = '1'
		FROM	DataOutARESC10UnumSTDLTDGroupLife DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'N'
		AND		DO.[TermReason] IS NOT NULL


		/**********************************************************************************************	
						Sent Terms Once
		**********************************************************************************************/
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutARESC10UnumSTDLTDGroupLife',
									@vcColumnName	= 'TermDate',
									@intTimeOrDays	= 1
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Do not send terms DataOut Records more than once', 1																
					
	
		SET @varLogMsg = 'Track Changes Logic'
		
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END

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
HEADER / TRAILER
*************************************************************************/

/*************************************************************************
	Populate eEnroll2 on 1st record only
*************************************************************************/

UPDATE	DO
SET		[eEnroll2] = NULL
FROM	DataOutARESC10UnumSTDLTDGroupLife DO
WHERE	DO.[mapJobsID] = @intJobsID

DECLARE @intRecordCount int
DECLARE @intTopRecordID int

SELECT	@intRecordCount = Count(*)
FROM	DataOutARESC10UnumSTDLTDGroupLife DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] IS NOT NULL

SELECT	top 1 @intTopRecordID = RecordID
FROM	DataOutARESC10UnumSTDLTDGroupLife DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] IS NOT NULL
ORDER BY
		DO.[MemberID]	ASC
	
			
UPDATE	DO
SET		[eEnroll2] = @intRecordCount
FROM	DataOutARESC10UnumSTDLTDGroupLife DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[RecordID]	=	@intTopRecordID	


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
