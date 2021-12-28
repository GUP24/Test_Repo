CREATE PROCEDURE stage.sp_JobLogic_Brevard_County_C07_Unipsych_EAP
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
			from Brevard County to Unipsych EAP

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Thuy Bui				11/12/2003

History:	Thuy Bui				11/12/2003	Created
			
			Thuy Bui				01/16/2004	Modified
												Version 2004.1
												Added Dependent record for 
													product 1 
													option 1, 2, 3, 4 (non opt out)
			
			Thuy Bui				02/10/2006	Take out product 1, option 10
			
			Thuy Bui				03/08/2006	Missing dependents record
			
			Richard Collins			06/27/2006	Converted to DP.NET
			
			Richard Collins			02/27/2007	TD #2098 (BAEDI) and ITG #48162
												Modified Termination Logic to sent terms forever.

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 43
SET		@intJobsID 			= 445
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Brevard_County_C07_Unipsych_EAP]	@intEmployersID, 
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

DECLARE	@varTableName			varchar(100)

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 43
	SET		@intJobsID 			= 445
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET	@varTableName = 'DataOutBrevardC07Unipsych'

SET @varStoredProc = 'sp_JobLogic_Brevard_County_C07_Unipsych_EAP'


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

/************************************************************
		Insert the DEPENDENT Data into  -- DataOutBrevardC07Unipsych --
************************************************************/
/*
INSERT	INTO DataOutBrevardC07Unipsych(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[SubscriberMapperID],
		[IsSubscriber],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
		[CardHolderSSN],
		[CardHolderLastName],
		[CardHolderFirstName],
		[CardHolderMI],
		[CardHolderDOB],
		[MemberSSN],
		[MemberLastName],
		[MemberFirstName],
		[MemberMI],
		[CardHolderAddress1],
		[CardHolderAddress2],
		[CardHolderCity],
		[CardHolderState],
		[CardHolderZip],
		[MemberDOB],
		[RelationshipCode],
		[MemberSex],
		[CardHolderEffectiveDate],
		[CardHolderEndDate],
		[CardHolderPlan],
		[CardHolderStatus],
		[HomePhone],
		[CardHolderDateHired],
		[CardHolderDepartment],
		[SpouseSSN],
		[ProductBAFFCode],
		[OptionBAFFCode],
		[CoverageLevelBAFFCode],
		[AdditionalInformation],
		[CampusProductsID],
		[CampusOptionsID],
		[CampuseeCoverageLevelsID],
		[ProcessOrder],
		[IncludeInFile],
		[ArchiveData],
		[ErrorFlag],
		[ActionFlag]
		)
		(
		SELECT 	DISTINCT
				@intEmployersID,                                                -- [mapEmployersID]
				@intJobsID,                                                     -- [mapJobsID]
				@intLogLoadID,                                              	-- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				P.[PersonsID],                                                  -- [PersonsID]
				P.[MapperID],                                           		-- [SubscriberMapperID]
				0,                                               				-- [IsSubscriber]
				P.[MapperID],                                            		-- [PersonsMapperID]
				D.[MapperID],                                         			-- [DependentsMapperID]
				D.[MapperID],                                                   -- [MapperID]
				P.[SSN],                                              			-- [CardHolderSSN]
				P.[LastName],                                         			-- [CardHolderLastName]
				P.[FirstName],                                        			-- [CardHolderFirstName]
				P.[MiddleName],                                               	-- [CardHolderMI]
				P.[DateOfBirth],                                              	-- [CardHolderDOB]
				D.[SSN],                                                  		-- [MemberSSN]
				D.[LastName],                                             		-- [MemberLastName]
				D.[FirstName],                                            		-- [MemberFirstName]
				D.[MiddleName],                                                 -- [MemberMI]
				P.[Address],                                         			-- [CardHolderAddress1]
				P.[Address2],                                         			-- [CardHolderAddress2]
				P.[City],                                             			-- [CardHolderCity]
				P.[State],                                            			-- [CardHolderState]
				P.[Zip],                                              			-- [CardHolderZip]
				D.[DateOfBirth],                                                  -- [MemberDOB]
				[RelationshipCode] = 
					CASE
						WHEN D.[eeDependentRelationID] = 2 THEN 'Spouse'
						ELSE 'Dependent'
					END,                                           				-- [RelationshipCode]
				D.[eeGenderID],                                                 -- [MemberSex]
				PC.[CoverageBeginDate],                                    		-- [CardHolderEffectiveDate]
				PC.[CoverageEndDate],                                          	-- [CardHolderEndDate]
				Null,                                             				-- [CardHolderPlan]
				Null,                                           				-- [CardHolderStatus]
				P.[HomePhone],                                                  -- [HomePhone]
				P.[HireDate],                                        			-- [CardHolderDateHired]
				EL.[Name],                                       				-- [CardHolderDepartment]
				[SpouseSSN] = 
					CASE
						WHEN D.[eeDependentRelationID] = 2 THEN D.[SSN]
						ELSE Null
					END,                                                  		-- [SpouseSSN]
				PROD.[EmployerKey],                                             -- [ProductBAFFCode]
				OPT.[EmployerKey],                                              -- [OptionBAFFCode]
				PC.[eeCoverageLevelsID],                                      	-- [CoverageLevelBAFFCode]
				Null,                                      						-- [AdditionalInformation]
				PC.[ProductsID],                                           		-- [CampusProductsID]
				PC.[OptionsID],                                            		-- [CampusOptionsID]
				PC.[eeCoverageLevelsID],                                   		-- [CampuseeCoverageLevelsID]
				Null,                                               			-- [ProcessOrder]
				1,                                              				-- [IncludeInFile]
				1,                                                				-- [ArchiveData]
				NULL,                                                           -- [ErrorFlag]
				NULL                                                            -- [ActionFlag]

		FROM 	Persons50 AS P
				INNER JOIN camEmployersLocation AS EL	ON 	EL.[EmployersID] 			= 	P.[EmployersID]
														AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
														AND EL.[LocationFlag] 			= 	0
				INNER JOIN PersonCoverage50 AS PC		ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
														AND	PC.[EmployersID] 			= 	P.[EmployersID]
														AND	PC.[PersonsID] 				= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD			ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
														AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
														AND	PROD.[EmployerKey]			=	'1'
				INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID] 			= 	PC.[EmployersID]
														AND	OPT.[ProductsID] 			= 	PC.[ProductsID]
														AND OPT.[OptionsID] 			= 	PC.[OptionsID]
														AND	OPT.[EmployerKey]			IN	('1', '2', '3', '4')
				INNER JOIN Dependents50 AS D			ON 	D.[mapJobsID] 				= 	P.[mapJobsID]
														AND	D.[EmployersID] 			= 	P.[EmployersID]
														AND	D.[PersonsID] 				= 	P.[PersonsID]
				INNER JOIN DependentCoverage50 AS DC	ON 	DC.[mapJobsID] 				= 	D.[mapJobsID]
														AND	DC.[EmployersID] 			= 	D.[EmployersID]
														AND	DC.[DependentsID] 			= 	D.[DependentsID]
														AND	DC.[PersonsCoverageID] 		= 	PC.[PersonsCoverageID]
		WHERE	P.[mapJobsID] = @intJobsID 
		)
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

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'CardHolderDOB', 			101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'MemberDOB', 				101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'CardHolderDateHired',		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'CardHolderEffectiveDate',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'CardHolderEndDate',		101


EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'CardHolderDOB', 			'/', ''
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'MemberDOB', 				'/', ''
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'CardHolderDateHired', 		'/', ''
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'CardHolderEffectiveDate', 	'/', ''
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'CardHolderEndDate', 		'/', ''


EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'CardHolderSSN', 		'-', ''
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'MemberSSN', 			'-', ''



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

		EXEC dbo.sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
										@intJobsID 				= @intJobsID,
										@varTableName			= @varTableName,
										@varActionFlag			= 'T',
										@varDOFieldName			= 'CardHolderEndDate',
										@intCoverageDate		= 1,
										@varCampusVersionTable	= '50',
										@varDateMinus1Day		= 'CoverageBeginDate',
										@varProductEmployerKey	= '1',
										@varDateForNulls		= @varValue,
										@intConvertDateFormat	= 101
										
										
										
		/**********************************************************************************************	
				Update Demographic Information from Campus for Records added back
				from the Archive data table.
		**********************************************************************************************/
		UPDATE	DO
		SET		[CardHolderDepartment] 	= 	CL.[Name]
		FROM	DataOutBrevardC07Unipsych AS DO
				INNER JOIN Persons50 AS P
					ON 		P.[mapJobsID] 				= DO.[mapJobsID]
					AND		P.[PersonsID] 				= CAST(DO.[AdditionalInformation] as int)
				INNER JOIN camEmployersLocation CL
					ON		CL.[EmployersLocationID]	= P.[EmployersLocationID]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ErrorFlag] IS NULL
		AND		ISNULL(DO.[ActionFlag], '') = 'T'								


	END


/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
--EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'DependentCareEligDate',				999, 	0
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'CardHolderEndDate', 	'/', ''
EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, @varTableName, 'SpouseSSN', 			'-', ''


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
