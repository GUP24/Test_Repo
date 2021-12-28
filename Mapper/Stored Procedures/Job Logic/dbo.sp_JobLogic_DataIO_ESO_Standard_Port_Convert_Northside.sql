
CREATE PROCEDURE [STAGE].[sp_JobLogic_DataIO_ESO_Standard_Port_Convert_Northside]
        (  
		        @intClientID		int,   
		        @intJobID			int,   
		        @intSystemID		int,  
		        @intJobRunLogID		int,  
		        @intTestMode		int,  
		        @intAuditMode		int,  
		        @intTrackChanges	int  
        )  


AS


/******************************************************************
Purpose :	This Proc will run Job Standard ESO job logic for Port / Convert files.

Inputs  :   ClientID
			JobID
			JobRunLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Bobby Viall				06/14/2011

History	:	Bobby Viall				08/16/2012
				added logic to NULL ErrorFlag for terms that were added back

			Larry Huse 4/19/16 - QC #204831 - 
				Changed logic that checked for terminationDate not null to check against 12/31/9999
						
			Larry Huse 9/9/16 - QC #206595
				Undid the changes made for 204831
Notes	:

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)

DECLARE @varParamList			varchar(200)
DECLARE @varLog					varchar(255)
DECLARE @varInterfaceSPName		varchar(50)
DECLARE @varLogComment			varchar(255)

DECLARE	@vcRegValue				varchar(255)  
DECLARE @intArchiveLoadLogID	int
DECLARE @dteCurrentDate DATETIME                      


SET NOCOUNT ON

SET @varStoredProc = object_name(@@procid) 


/******************************************************************                        
  Set Run Date                        
*******************************************************************/                         
SET @varLogMsg = 'Set Run Date'                         
                        
EXEC sp_mapGetDBRegValue @intClientID,                         
       @intJobID,                         
       'JobRunDate',                        
       @vcRegValue OUTPUT                        
                               
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)                        
BEGIN                        
 set @dteCurrentDate = GetDate()
END                        
ELSE                        
BEGIN                        
 set @dteCurrentDate = convert(datetime,@vcRegValue)
END                        


SET @vcRegValue = NULL        


/*************************************************************************
	Clear out PersonCoverage66 for those 
	products / options not in the ESO configuration
*************************************************************************/
/*
SET @varLogMsg = 'Clear out PersonCoverage66 non-configured ESO'

DELETE	PC
FROM	PersonCoverage66 PC
		INNER JOIN camProducts 			AS PROD
			ON 	PROD.[ClientID]			=	PC.[ClientID]
			AND	PROD.[ProductsID] 		= 	PC.[ProductsID]
		INNER JOIN camOptions 			AS OPT
			ON 	OPT.[ClientID]			=	PC.[ClientID]
			AND	OPT.[ProductsID] 			= 	PC.[ProductsID]
			AND OPT.[OptionsID] 			= 	PC.[OptionsID]
		LEFT JOIN mapJobsESOConfig Config
			ON	Config.[mapJobsID]			=	PC.[mapJobID]
			AND	Config.[ProductBAFFCode]	=	PROD.[EmployerKey]
			AND Config.[OptionBAFFCode]		=	OPT.[EmployerKey]			
WHERE	PC.[mapJobID] = @intJobID
AND		Config.[ProductBAFFCode] IS NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
*/
/*************************************************************************
	CLIENT SPECIFIC TABLES
	Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
/*
SET @varLogMsg = 'Dynamic Mapping'

EXEC sp_br_DataIO_DynamicMapping	@intClientID, 
									@intJobID, 
									@intJobRunLogID, 
									1

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
*/

/*************************************************************************
	Execute ESO Job Specific Logic
	Parameter List = @intClientID, @intJobID, @intJobRunLogID, @intTestMode, @intAuditMode	
	Execute this stored procedure once per Code Section
*************************************************************************/
SET		@varParamList = ' ' + CAST(@intClientID as varchar) + ', ' + CAST(@intJobID as varchar) + ', ' + CAST(@intJobRunLogID as varchar) + ', ' + CAST(@intTestMode as varchar) + ', ' + CAST(@intAuditMode as varchar) + ', ' + CAST(@intTrackChanges as varchar)
SET		@varLog = 'Parameter list for sp_ESO_JobLogic :' + @varParamList
EXEC	sp_dp_LogDataProcessorState		@intJobID, @intJobRunLogID, 0, @varInterfaceSPName, @varLog

EXEC sp_br_ExecuteJobLogic 		@intClientID, 
								@intJobID, 
								'sp_ESO_JobLogic',  	
								@varParamList,
								@intError OUTPUT

IF(@intError > 1)  -- 1 is the error for job logic SP not specified
	BEGIN
		SET	@intError = 8
		GOTO ERRORHANDLER
	END

IF(@intError = -1)
	BEGIN
		EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varInterfaceSPName, 'DEBUG HALT prior to execution of JobLogic', 0, 0
		RAISERROR('DEBUG HALT prior to execution of ESO JobLogic', 16, 1)
		RETURN
	END
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varInterfaceSPName, 'Completed ESO Job Logic Stored Procedure'



/*************************************************************************
	CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions for ESO Table - PreTrackChanges '

EXEC sp_DataIO_Conversion_ForJobTables	@intClientID, @intJobID, @intJobRunLogID	

EXEC sp_dp_LogDataProcessorState		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
	BUSINESS RULES - ESO Formatting
*************************************************************************/
SET @varLogMsg = 'Business Rules - ESO Master Formatting Complete - PreTrackChanges'

EXEC sp_br_DataIO_ESO_MasterFormatting		@intClientID, @intJobID, @intJobRunLogID

EXEC sp_dp_LogDataProcessorState			@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


/***********************************************************
	UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		EXEC	sp_mapGetDBRegValue @intClientID, 
									@intJobID, 
									'RestoreArchiveFromLoadLogID',
									@vcRegValue OUTPUT
							
		SET		@intArchiveLoadLogID = ISNULL(@vcRegValue,-1)

		DELETE FROM ArchiveDataIOESO WHERE mapJobId = @intJobID

		IF @intArchiveLoadLogID <> -1
			BEGIN
				INSERT INTO ArchiveDataIOESO SELECT * FROM ArchiveDataIOESOHistory WHERE mapArchiveBeginLogID <= @intArchiveLoadLogID AND mapArchiveEndLogID >= @intArchiveLoadLogID AND mapJobId = @intJobID
			END

		/*********************************************
				Flag the New Records with an N
		*********************************************/
		SET @varLogMsg = 'sp_DataIO_Change_Mark_New_Records_All'
		
		EXEC sp_DataIO_Change_Mark_New_Records_All		@intClientID, 
														@intJobID, 
														@vcAdditionalClause	= '',
														@intAddBackTerm		= 1,
														@intAddBackChange	= 0
														
		UPDATE	DataIOESO
		SET		ErrorFlag		= NULL
		WHERE	mapJobID		= @intJobID
			AND	mapActionCode	= 'T'

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1


		/*************************************************************************
			Execute ESO Track Changes Specific Logic
			Parameter List = @intClientID, @intJobID, @intJobRunLogID, @intTestMode, @intAuditMode

			Execute this stored procedure once per Code Section
		*************************************************************************/
		SET @varParamList = ' ' + CAST(@intClientID as varchar) + ', ' + CAST(@intJobID as varchar) + ', ' + CAST(@intJobRunLogID as varchar) + ', ' + CAST(@intTestMode as varchar) + ', ' + CAST(@intAuditMode as varchar) + ', ' + CAST(@intTrackChanges as varchar)

		SET  @varLog = 'Parameter list for sp_ESO_TrackChanges_Logic :' + @varParamList
		EXEC sp_dp_LogDataProcessorState	@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLog 				


		EXEC sp_br_ExecuteJobLogic 		@intClientID, 
										@intJobID, 
										'sp_ESO_TrackChanges_Logic',  	
										@varParamList,
										@intError OUTPUT

		IF(@intError > 1)  -- 1 is the error for job logic SP not specified
			BEGIN
				SET	@intError = 8
				GOTO ERRORHANDLER
			END

		IF(@intError = -1)
			BEGIN
				EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'DEBUG HALT prior to execution of JobLogic', 0, 0
				RAISERROR('DEBUG HALT prior to execution of ESO Track Changes Logic', 16, 1)
				RETURN
			END

		EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varInterfaceSPName, 'Completed ESO Job Logic Stored Procedure'

		/**********************************************************************************************	
				Update demographic information for records added back from the Archive data table.
		**********************************************************************************************/
		
		SET @varLogMsg = 'Default demographic information update for records added back from Archive'
		
		UPDATE	DO
		SET		[FirstName] 		= 	P.[NameFirst],
				[MiddleInitial] 	= 	LEFT(P.[NameMiddle],1),
				[LastName] 			= 	P.[NameLast],
				[HomePhone]			=	P.[HomePhone],
				[WorkPhone]			=	P.[WorkPhone],
				[StreetAddress1]	=	P.[Address1],
				[StreetAddress2]	=	P.[Address2],
				[City]				=	P.[City],
				[State]				=	P.[State],
				[ZipCode]			=	P.[Zip],
				[Gender]			=	P.[GenderCode],
				[Email]				=	P.[Email],
				[BirthDate]			=	P.[BirthDate],
				[HireDate]			=	P.[HireDate]
		FROM	DataIOESO DO
		INNER JOIN DataIOMember P
			ON 	P.[mapJobID]			= DO.[mapJobID]
			AND P.[MemberID]			= DO.[MemberID]
			AND P.[mapDirectionFlag]	= 0
		WHERE	DO.[mapJobID]			= @intJobID
			AND	DO.[ActionFlag]			= 'T'
		
		EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
		
		SET @varLogMsg = 'Middle Initial set to null'      
       
		update DataIOESO
		set MiddleInitial = null
		where mapJobid = @intJobID
		and ltrim(rtrim(MiddleInitial)) = ''

		EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR      


		/*************************************************************************
			CONVERSION
		*************************************************************************/
		SET @varLogMsg = 'Conversions for ESO Table - PostTrackChanges'

		EXEC sp_DataIO_Conversion_ForJobTables	@intClientID, @intJobID, @intJobRunLogID

		EXEC sp_dp_LogDataProcessorState		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
		
		
		/*************************************************************************
			BUSINESS RULES - ESO Formatting
		*************************************************************************/
		SET @varLogMsg = 'Business Rules - ESO Date Formatting - PostTrackChanges'

		EXEC sp_br_DataIO_ESO_MasterFormatting		@intClientID, @intJobID, @intJobRunLogID

		EXEC sp_dp_LogDataProcessorState			@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
		
		
		/**********************************************************************************************	
				Send terms only once
		**********************************************************************************************/
		
		
		/*************************************************************************
			Get Job Registry Key Value for SendTermsOnce
		*************************************************************************/
	
		EXEC	sp_mapGetDBRegValue @intClientID, 
									@intJobID, 
									'SendTermsOnce',
									@vcRegValue OUTPUT
		
		IF(@vcRegValue = '1')
			BEGIN
				SET @varLogMsg = 'Error #99 - Error records sent previously'

				UPDATE	DO
				SET		ErrorFlag		= '99',
						mapErrorCode	= '99'
				FROM	DataIOESO DO
				INNER JOIN ArchiveDataIOESO ADO
					ON 	DO.[mapJobID] 			= ADO.[mapJobID]
					AND DO.[MemberID] 			= ADO.[MemberID]
					AND DO.[mapDirectionFlag] 	= ADO.[mapDirectionFlag]
					AND DO.[ActionFlag]			= ADO.[ActionFlag]
					AND DO.[ActionFlag]			= 'T'
					AND	ISNULL(ADO.[ErrorFlag],'') != '97'	-- Added qualifier to allow Error #99 (Error records sent previously) to continue and function
				WHERE	DO.[mapJobID]			= @intJobID
					AND	DO.[ErrorFlag]			IS NULL
				
				EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

			END
		
		/*************************************************************************
			Get Job Registry Key Value for ESO_PC_SendNoTermsPastXDays
		*************************************************************************/
		DECLARE @intSendNoTermsPastXDays as int
	
		EXEC	sp_mapGetDBRegValue @intClientID, 
									@intJobID, 
									'DataIO_ESO_PC_SendNoTermsPastXDays',
									@vcRegValue OUTPUT
		
		IF(ISNULL(@vcRegValue,'') != '')
			BEGIN			
				-- check to see that registry key is numeric
				IF(ISNumeric(@vcRegValue) = 1)
					BEGIN					
						SET @intSendNoTermsPastXDays = CAST(@vcRegValue as int)
						
						SET @varLogMsg = 'Error #98 - Error records sent too many days in the past'

						/* lsh 4/19/16 - QC #204831 - Changed logic that checked for terminationDate not null
						to check against 12/31/9999
						*/

						/* lsh 9/9/16 - QC #206595 - Reversed changes for 204831 */


						UPDATE	DO
						SET		ErrorFlag				= '98',
								mapErrorCode			= '98'
						FROM	DataIOESO DO
						WHERE	DO.[mapJobID]			= @intJobID
							AND DO.[mapDirectionFlag]	= 0
							AND	DO.[ErrorFlag]			IS NULL
--							and isnull(DO.TerminationDate,'12/31/9999') != '12/31/9999'
							AND	DO.[TerminationDate]	IS NOT NULL
							AND	DO.[ActionFlag]			= 'T'
							AND	DateDiff(d,CAST(DO.[TerminationDate] as datetime),@dteCurrentDate) > @intSendNoTermsPastXDays
						
						EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
					
					END
			END		

		/*************************************************************************
			QC#97451
			Get Job Registry Key Value for ESO_PC_SendNoFutureTerms
		*************************************************************************/
		EXEC	sp_mapGetDBRegValue @intClientID, 
									@intJobID, 
									'DataIO_ESO_PC_SendNoFutureTerms',
									@vcRegValue OUTPUT
		
		IF(ISNULL(@vcRegValue,'') != '')
			BEGIN			
				-- check to see that registry key is set to 1 to active logic
				IF(@vcRegValue = '1')
					BEGIN					
						SET @intSendNoTermsPastXDays = CAST(@vcRegValue as int)
						
						SET @varLogMsg = 'Error #97 - Error future terms'

						/* lsh 4/19/16 - QC #204831 - Changed logic that checked for terminationDate not null
						to check against 12/31/9999
						*/

						/* lsh 9/9/16 - QC #206595 - Reversed changes for 204831 */


						UPDATE	DO
						SET		ErrorFlag				= '97',
								mapErrorCode			= '97'
						FROM	DataIOESO DO
						WHERE	DO.[mapJobID]			= @intJobID
							AND DO.[mapDirectionFlag]	= 0
							AND	DO.[ErrorFlag]			IS NULL
--							and isnull(DO.TerminationDate,'12/31/9999') != '12/31/9999'
							AND	DO.[TerminationDate]	IS NOT NULL
							AND	DO.[ActionFlag]			= 'T'
							AND	DateDiff(d,CAST(DO.[TerminationDate] as datetime),getdate()) < 0
						
						EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
					
					END
			END		
		
		SET @varLogMsg = 'Track Changes Logic'

		EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1

	END


RETURN



ERRORHANDLER:
	--Get the SP Name
	SELECT	@varSPName = object_name(@@procid)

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
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO



EXEC DBA.StageToDBO

GO