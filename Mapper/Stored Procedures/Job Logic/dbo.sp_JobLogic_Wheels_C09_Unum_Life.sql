CREATE PROCEDURE stage.sp_JobLogic_Wheels_C09_Unum_Life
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
			from Campus (ICW) to Unum 

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		11/16/2005	Created

History:	Richard W Collins		05/16/2006	Modified
			Converted to DP.NET prior to deployment to Production

			Gopala					01/23/2008	Modified	TD #2723
			Updated Signature Date = Null if not new hire.

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 22
SET		@intJobsID 			= 792
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Wheels_C09_Unum_Life]	@intEmployersID, 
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

	SET 	@intEmployersID		= 22
	SET		@intJobsID 			= 792
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Wheels_C09_Unum_Life'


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

EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutWheelsC09UnumLTD', 'DOH', 						110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutWheelsC09UnumLTD', 'TermDate', 				110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutWheelsC09UnumLTD', 'DOB', 					110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutWheelsC09UnumLTD', 'SignatureDate', 					110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutWheelsC09UnumLTD', 'EffectiveDate', 					110

EXEC sp_br_Roundto2Decimal 			@intEmployersID, @intJobsID, 'DataOutWheelsC09UnumLTD', 'Salary',	 12, 	1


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
				data and class
		**********************************************************************************************/
		SET @varLogMsg = 'Update Term add-back with recent Demographic data from Campus'	
		
		UPDATE		DO
		SET			Class 		=	c.[EmployerKey],
					FirstName	=	P.[FirstName],
					MiddleName	=	P.[MiddleName],
					LastName	=	P.[LastName],
					DOB			=	P.[DateOfBirth],
					Suffix		=	P.[NameSuffix],
					DOH			=	P.[AdjustedHireDate]
		FROM		DataOutWheelsC09UnumLTD	DO
					INNER JOIN Persons50 AS P				
						ON	P.[mapJobsID]		=	DO.[mapJobsID]
						AND	P.[PersonsID]		=	DO.[PersonsID]
					INNER JOIN PersonSalaryValue50 AS PSV
						ON	PSV.[mapJobsID]		=	P.[mapJobsID]
						AND	PSV.[EmployersID]	=	P.[EmployersID]
						AND	PSV.[PersonsID]		=	P.[PersonsID]
					INNER JOIN PersonCoverage50 PC
						ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
						AND	PC.[PersonsID]		=	DO.[PersonsID] 
					INNER JOIN camProducts AS PROD
						ON  	PROD.[EmployersID] 	= 	PC.[EmployersID]
						AND 	PROD.[ProductsID] 	= 	PC.[ProductsID]
						AND		PROD.[EmployerKey]	=	'6'
					INNER JOIN camOptions AS OPT
						ON  	OPT.[EmployersID] 	= 	PC.[EmployersID]
						AND 	OPT.[ProductsID] 	= 	PC.[ProductsID]
						AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]		
						AND		OPT.[EmployerKey]	=	'1'
					INNER JOIN camClasses as c
						ON		c.[eeClassID]		=	P.[eeClassID]
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			DO.[ActionFlag]	=	'T'
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
			
		/***********************************************************
			Update Term Reason and Term Date
		***********************************************************/
		SET @varLogMsg = 'Update Term Reason'	
		
		UPDATE		DO
		SET			[TermReason]	=	CASE
											WHEN P.[eeClassID] = 2 THEN 'CT'
											ELSE
												CASE
													WHEN P.[eePersonStatusID] = 1 THEN 'TE'
													WHEN P.[eePersonStatusID] = 2 THEN 'DT'
													WHEN P.[eePersonStatusID] = 3 THEN 'RT'
												END
										END,
												
					[TermDate]		=	CASE
											WHEN P.[eeClassID] = 2 THEN PC.[CoverageEndDate]
											ELSE
												CASE
													WHEN P.[eePersonStatusID] = 1 THEN P.[TerminationDate]
													WHEN P.[eePersonStatusID] = 2 THEN P.[DeathDate]
													WHEN P.[eePersonStatusID] = 3 THEN P.[RetirementDate]
												END
										END
		FROM		DataOutWheelsC09UnumLTD DO
						INNER JOIN Persons50 AS P				
							ON	P.[mapJobsID]		=	DO.[mapJobsID]
							AND	P.[PersonsID]		=	DO.[PersonsID]
						LEFT JOIN PersonCoverage50 PC
							ON 	PC.[mapJobsID]		=	DO.[mapJobsID]
							AND	PC.[PersonsID]		=	DO.[PersonsID] 
						INNER JOIN camProducts AS PROD
							ON  	PROD.[EmployersID] 	= 	PC.[EmployersID]
							AND 	PROD.[ProductsID] 	= 	PC.[ProductsID]
							AND		PROD.[EmployerKey]	=	'6'
						INNER JOIN camOptions AS OPT
							ON  	OPT.[EmployersID] 	= 	PC.[EmployersID]
							AND 	OPT.[ProductsID] 	= 	PC.[ProductsID]
							AND 	OPT.[OptionsID] 	= 	PC.[OptionsID]		
						AND		OPT.[EmployerKey]	=	'1'
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			
			(
					P.[eePersonStatusID]	in (1,2,3)
				OR
					P.[eeClassID] = 2
			)
		AND			DO.[ActionFlag] = 'T'
		
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
			
				
		/**********************************************************************************************	
				Update Signature Date = Null if not new hire TD #2723
		**********************************************************************************************/
		UPDATE		DO
		SET			SignatureDate 		=	NULL
		FROM		DataOutWheelsC09UnumLTD	DO
		WHERE		DO.[mapJobsID]	=	@intJobsID
		AND			DO.[ActionFlag] <> 'N'


		/**********************************************************************************************	
				Do not send terms more than once
		**********************************************************************************************/
		
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutWheelsC09UnumLTD',
									@vcColumnName	= 'TermDate',
									@intTimeOrDays	= 1
		
		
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
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutWheelsC09UnumLTD', 'DOH', 						110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutWheelsC09UnumLTD', 'TermDate', 				110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutWheelsC09UnumLTD', 'DOB', 					110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutWheelsC09UnumLTD', 'SignatureDate', 					110
EXEC sp_br_ChangeDateFormat 		@intEmployersID, @intJobsID, 'DataOutWheelsC09UnumLTD', 'EffectiveDate', 					110

--EXEC sp_br_Roundto2Decimal 			@intEmployersID, @intJobsID, 'DataOutWheelsC09UnumLTD', 'Salary',	 12, 	1

/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID
								
/*************************************************************************
	Only Sent records for eePersonStatusID 1,2 or 3
*************************************************************************/
SET @varLogMsg = 'Only Sent records for eePersonStatusID 1,2 or 3'	

UPDATE	DO
SET		[ErrorFlag] = '1'
FROM	DataOutWheelsC09UnumLTD	DO
		INNER JOIN Persons50 AS P				
			ON	P.[mapJobsID]		=	DO.[mapJobsID]
			AND	P.[PersonsID]		=	DO.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		(P.[eePersonStatusID] NOT IN (1,2,3) AND P.[eeClassID] != 2)
AND		ISNULL(DO.[ActionFlag],'') = 'T'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	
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
SET @varLogMsg = 'Clear eEnroll2 field'

UPDATE	DO
SET		[eEnroll2] = NULL
FROM	DataOutWheelsC09UnumLTD DO
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
DECLARE @intRecordCount int
DECLARE @intTopRecordID int

SELECT	@intRecordCount = Count(*)
FROM	DataOutWheelsC09UnumLTD DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] IS NOT NULL

SELECT	top 1 @intTopRecordID = RecordID
FROM	DataOutWheelsC09UnumLTD DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] IS NOT NULL
ORDER BY
		DO.[MemberID]	ASC
	

SET @varLogMsg = 'Update eEnroll2 field for 1st record only'
			
UPDATE	DO
SET		[eEnroll2] = @intRecordCount
FROM	DataOutWheelsC09UnumLTD DO
WHERE	DO.[mapJobsID] 	= 	@intJobsID
AND		DO.[RecordID]	=	@intTopRecordID	

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
	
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
