CREATE PROCEDURE [STAGE].[sp_JobLogic_Euro_C25_BRI_FSA_Terminations]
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
			data feed from Euro to BRI for all FSA Changed Elections

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Eric Vaughn		03/10/2008	TD #2886 (BAEDI) and ITG #75942

History:	Eric Vaughn		06/24/2008	TD #3038 (BAEDI) - Fixed Term logic to only populate Term Date for
							EE's who terminated employment, not opt-outs.
							
			Anthony Bowman	10/16/2008	TD #3126
							Change FSADateOfTermination = CoverageEndDate


			Gopala			12/12/2008	TD #3303
			Modified EmployerID Mapping. Removed Concatenation.
			
			Anthony Bowman	02/25/2009	TD #3411
			Error out Active employees that waive coverage
			
Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 45
SET		@intJobsID 			= 1069
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Euro_C25_BRI_FSA_Terminations]		@intEmployersID, 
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

	SET 	@intEmployersID		= 45
	SET		@intJobsID 			= 1069
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Euro_C25_BRI_FSA_Terminations'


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

-- Update EmployerID to From OrgField5 using carEuroBRIFSA conversion table

EXEC sp_br_Euro_EmployerIDValue @intJobsID, 'DataOutEuroC25BRIFSA', 'EmployerID'

/* TD #3303
-- Append OrgField5 to EmployerID 
SET @varLogMsg = 'Append OrgField5 to EmployerID '

UPDATE	DO
SET		EmployerID = DO.[EmployerID] + ISNULL(Org5.[EmployerKey],'')
FROM	DataOutEuroC25BRIFSA DO
		INNER JOIN Persons50 P
			ON	P.[mapJobsID]				=	DO.[mapJobsID]
			AND P.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN PersonOrgValue50 AS COrg
			ON	COrg.[EmployersID]			=	P.[EmployersID]
			AND	COrg.[PersonsID]			=	P.[PersonsID]
		INNER JOIN camOrgFieldsValues31 AS Org5	
			ON	Org5.[EmployersID]			=	COrg.[EmployersID]
			AND	Org5.[OrgFieldID]			=	COrg.[OrgField5ID]			
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			
*/	

	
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

EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutEuroC25BRIFSA', 'MemberID', '-', '', 0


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
											@vcAdditionalClause	= ' AND ISNULL(A.[ProductBAFFCode],'''') = ISNULL(B.[ProductBAFFCode],'''') ',
											@intAddBackTerm		= 1,
											@intAddBackChange	= 0



											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END
	
	END			
			
			

/*********************************************************
		Error out old Terms
*********************************************************/		
SET @varLogMsg = 'Error out old Terms'

UPDATE	DO
SET		[ErrorFlag] = '1'
FROM	DataOutEuroC25BRIFSA DO
INNER JOIN ArchiveDataOutEuroC25BRIFSA ADO
					ON 	ADO.[mapJobsID] 		= 	DO.[mapJobsID]
					AND	ADO.[PersonsID]			=	DO.[PersonsID]
					AND	ADO.[ProductBAFFCode]	=	DO.[ProductBAFFCode]
WHERE	DO.[mapJobsID] = @intJobsID
AND		ISNULL(ADO.[ActionFlag],'') = 'T'
AND		ISNULL(DO.[ActionFlag],'') = 'T'

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
	
/*********************************************************
		Error out Active employees that waive coverage
		TAB : TD #3411
		
*********************************************************/		
SET @varLogMsg = 'Error out Active employees that waive coverage'

UPDATE	DO
SET		[ErrorFlag] = '2'
FROM	DataOutEuroC25BRIFSA DO
INNER JOIN Persons50 P
					ON 	P.[mapJobsID] 		= 	DO.[mapJobsID]
					AND	P.[PersonsID]			=	DO.[PersonsID]
					AND P.[eePersonStatusID] = 14
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ActionFlag] = 'T'
AND		DO.[ErrorFlag] is null

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
			

/*************************************************************************
	TD #3126
		TAB:	Change FSADateOfTermination = CoverageEndDate
*************************************************************************/

/*************************************************************************
	Pull Term Dates From Persons50
*************************************************************************/
-- Populate FSADateOfTermination for Product 19
SET @varLogMsg = 'Populate FSADateOfTermination'

UPDATE	DO
SET		DO.[FSADateOfTermination] = ISNULL(PC.[CoverageEndDate],'')
FROM	DataOutEuroC25BRIFSA DO
INNER JOIN PersonCoverage50 PC
					ON	PC.[PersonsID]			=	DO.[PersonsID]
INNER JOIN camProducts PROD
					ON PROD.EmployerKey			=	19
WHERE	DO.[mapJobsID] = @intJobsID
		AND DO.[ActionFlag] = 'T'
		AND	PC.[CoverageEndDate] IS NOT NULL 
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			
	
-- Populate FSADateOfTermination for Product 20
SET @varLogMsg = 'Populate FSADateOfTermination'

UPDATE	DO
SET		DO.[FSADateOfTermination] = ISNULL(PC.[CoverageEndDate],'')
FROM	DataOutEuroC25BRIFSA DO
INNER JOIN PersonCoverage50 PC
					ON	PC.[PersonsID]			=	DO.[PersonsID]
INNER JOIN camProducts PROD
					ON PROD.EmployerKey			=	20
WHERE	DO.[mapJobsID] = @intJobsID
		AND DO.[ActionFlag] = 'T'
		AND	PC.[CoverageEndDate] IS NOT NULL 
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

-- Populate NoClaimsFromDate
SET @varLogMsg = 'Populate NoClaimsFromDate'

UPDATE	DO
SET		DO.[NoClaimsFromDate] = DateAdd(d,1,DO.[FSADateOfTermination])
FROM	DataOutEuroC25BRIFSA DO
WHERE	DO.[mapJobsID] = @intJobsID
		AND DO.[ACTIONFLAG] = 'T'
		AND DO.[FSADateOfTermination] IS NOT NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR			


	
	

/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC25BRIFSA', 'NoClaimsFromDate',	101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroC25BRIFSA', 'FSADateOfTermination',	101, 	0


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