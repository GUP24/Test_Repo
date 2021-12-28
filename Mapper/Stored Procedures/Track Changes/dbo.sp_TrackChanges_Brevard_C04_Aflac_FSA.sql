CREATE PROCEDURE stage.sp_TrackChanges_Brevard_C04_Aflac_FSA
								(	
									@intEmployersID		as int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes between the P01 Payroll files


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui				12/02/2003

History:	Thuy Bui				12/02/2003	Created

			Thuy Bui				05/24/2004	Modified
			Added @vcAdditionalClause	= ' AND ISNULL(A.[ProductBAFFCode], '''') = ISNULL(B.[ProductBAFFCode], '''') ',

			Richard W Collins			08/04/2004	Modified
			Added code to limit products to 840,841 - Rolled back on 8/9/2004
Notes:		

Sample:

exec 	sp_TrackChanges_Brevard_C04_Aflac_FSA	24, 447, 1, -1
*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @intBaseTranCount	int
DECLARE	@intRecordID 		int

DECLARE	@varValue	varchar(255)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intTestMode		int
	DECLARE	@intFileLoadLogID	int

	SET @intEmployersID 		= 24
	SET @intJobsID 				= 447
	SET	@intTestMode			= 1
	SET	@intFileLoadLogID		= -1
*/

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT


/*********************************************
		Flag the New Records with a N
*********************************************/
EXEC sp_Change_Mark_New_Records		@intEmployersID, 
									@intJobsID, 
									@vcAdditionalClause	= ' AND ISNULL(A.[ProductBAFFCode], '''') = ISNULL(B.[ProductBAFFCode], '''') ',
									@intAddBackTerm		= 1,
									@intAddBackChange	= 0

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

/*************************************************************************
		Err records in DataOutBrevardC04AflacFSATerminate with 
		ActionFlag = 'T' due to sp_Change_Mark_New_Records adding back
		term record
*************************************************************************/
UPDATE	DOT
SET		[ErrorFlag] = 2
FROM 	DataOutBrevardC04AflacFSATerminate	AS DOT
WHERE	DOT.[mapJobsID] = @intJobsID
AND		DOT.[ActionFlag] = 'T'


/**********************************************************************************************	
		Set Coverage End Date for termed records
**********************************************************************************************/
SET		@varValue = CAST(GETDATE() as varchar)

exec 	sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
							@intJobsID 				= @intJobsID,
							@varTableName			= 'DataOutBrevardC04AflacFSAActive',
							@varActionFlag			= 'T',
							@varDOFieldName			= 'CoverageEndDate',
							@intCoverageDate		= 1,
							@varCampusVersionTable	= '50',
							@varDateMinus1Day		= 'CoverageBeginDate',
							@varProductEmployerKey	= '19',
							@varDateForNulls		= @varValue,
							@intConvertDateFormat	= 101,
							@TermOnly				= 1,
							@intUseEmployerKey		= 1


exec 	sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
							@intJobsID 				= @intJobsID,
							@varTableName			= 'DataOutBrevardC04AflacFSAActive',
							@varActionFlag			= 'T',
							@varDOFieldName			= 'CoverageEndDate',
							@intCoverageDate		= 1,
							@varCampusVersionTable	= '50',
							@varDateMinus1Day		= 'CoverageBeginDate',
							@varProductEmployerKey	= '20',
							@varDateForNulls		= @varValue,
							@intConvertDateFormat	= 101,
							@TermOnly				= 1,
							@intUseEmployerKey		= 1


/************************************************************
		TNB 20040526
		Calculate YearToDateAmountDeducted for terminated record
************************************************************/
UPDATE	DOA
SET		[AdditionalInformation] = 
			CASE
				WHEN DATEDIFF(mm, CAST(DOA.[EffectiveDate] AS datetime), CAST(DOA.[CoverageEndDate] AS datetime)) > 0 
					THEN CAST(PC.[MonthlyCostPre] * DATEDIFF(mm, CAST(DOA.[EffectiveDate] AS datetime), CAST(DOA.[CoverageEndDate] AS datetime)) AS varchar(20))
				ELSE NULL				
			END
FROM 	DataOutBrevardC04AflacFSAActive	AS DOA
		INNER JOIN camProducts 		AS PROD ON	PROD.[EmployerKey] 	IN 	('19', '20')
											AND PROD.[EmployerKey] 	= 	DOA.[ProductBAFFCode]
		INNER JOIN camOptions 		AS OPT	ON	OPT.[ProductsID] 	= 	PROD.[ProductsID]
											AND OPT.[OptOutFlag]	=	0
		INNER JOIN PersonCoverage50 AS PC	ON 	PC.[mapJobsID] 		=	DOA.[mapJobsID]
											AND	PC.[ProductsID]		=	PROD.[ProductsID]
WHERE	DOA.[mapJobsID] = @intJobsID
AND		DOA.[ActionFlag] = 'T'
AND		DOA.[CoverageEndDate] IS NOT NULL


/************************************************************
		Insert the PERSON Data into  -- DataOutBrevardC04AflacFSATerminate
		Move records in DataOutBrevardC04AflacFSAActive with CoverageEndDate
		to DataOutBrevardC04AflacFSATerminate
************************************************************/
INSERT	INTO DataOutBrevardC04AflacFSATerminate(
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
		[SocialSecurityNumber],
		[LastName],
		[FirstName],
		[MiddleInitial],
		[TypeOfAccount],
		[TermDate],
		[DateOfLastPayrollDeduction],
		[YearToDateAmountDeducted],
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
		SELECT DISTINCT
				@intEmployersID,                                               		-- [mapEmployersID]
				@intJobsID,                                                    		-- [mapJobsID]
				DOA.[mapFileLoadLogID],                                             -- [mapFileLoadLogID]
				--RecordID,                                                    		-- [RecordID]
				DOA.[PersonsID],                                                    -- [PersonsID]
				DOA.[SubscriberMapperID],                                           -- [SubscriberMapperID]
				DOA.[IsSubscriber],                                                 -- [IsSubscriber]
				DOA.[PersonsMapperID],                                              -- [PersonsMapperID]
				DOA.[DependentsMapperID],                                           -- [DependentsMapperID]
				DOA.[MapperID],                                                     -- [MapperID]
				DOA.[SocialSecurityNumber],                                         -- [SocialSecurityNumber]
				DOA.[LastName],                                                     -- [LastName]
				DOA.[FirstName],                                                    -- [FirstName]
				DOA.[MiddleInitial],                                                -- [MiddleInitial]
				DOA.[ProductBAFFCode],                                              -- [TypeOfAccount]
				DOA.[CoverageEndDate],                                              -- [TermDate]
				Null,                                   							-- [DateOfLastPayrollDeduction]
				Null,                                     							-- [YearToDateAmountDeducted]
				DOA.[ProductBAFFCode],                                              -- [ProductBAFFCode]
				DOA.[OptionBAFFCode],                                               -- [OptionBAFFCode]
				DOA.[CoverageLevelBAFFCode],                                        -- [CoverageLevelBAFFCode]
				DOA.[AdditionalInformation],                                        -- [AdditionalInformation]
				DOA.[CampusProductsID],            -- [CampusProductsID]
				DOA.[CampusOptionsID],                                              -- [CampusOptionsID]
				DOA.[CampuseeCoverageLevelsID],                                     -- [CampuseeCoverageLevelsID]
				DOA.[ProcessOrder],                                                 -- [ProcessOrder]
				DOA.[IncludeInFile],                                                -- [IncludeInFile]
				DOA.[ArchiveData],                                                  -- [ArchiveData]
				NULL,                                                           	-- [ErrorFlag]
				'T'                                                            		-- [ActionFlag]

		FROM 	DataOutBrevardC04AflacFSAActive	AS DOA
		WHERE	DOA.[mapJobsID] = @intJobsID
		AND	DOA.[CoverageEndDate] IS NOT NULL
		)


/*************************************************************************
		TNB 20040526
		YearToDateAmountDeducted
*************************************************************************/
UPDATE	DOT
SET		[YearToDateAmountDeducted] = LEFT([AdditionalInformation], 20)
FROM 	DataOutBrevardC04AflacFSATerminate	AS DOT
WHERE	DOT.[mapJobsID] = @intJobsID
AND		DOT.[AdditionalInformation] IS NOT NULL


/*************************************************************************
		Err records in DataOutBrevardC04AflacFSAActive with CoverageEndDate
*************************************************************************/
UPDATE	DOA
SET		[ErrorFlag] = 3
FROM 	DataOutBrevardC04AflacFSAActive	AS DOA
WHERE	DOA.[mapJobsID] = @intJobsID
AND		DOA.[CoverageEndDate] IS NOT NULL
AND		DOA.[ActionFlag] = 'T'


/*************************************************************************
		Err records in DataOutBrevardC04AflacFSATerminate with 
		CoverageEndDate greater than 30 days from today date
*************************************************************************/
UPDATE	DOT
SET		[ErrorFlag] = 4
FROM 	DataOutBrevardC04AflacFSATerminate	AS DOT
WHERE	DOT.[mapJobsID] = @intJobsID
AND		DOT.[ActionFlag] = 'T'
AND		DOT.[ErrorFlag] IS NULL
AND		DATEDIFF(dd, DOT.[TermDate], GETDATE()) >= 30


--EXEC sp_br_ReplaceField			@intEmployersID, @intJobsID, 'DataOutNorthsideC12HumanaBasicLife', 'BenefitTerminationDate', 		'.', '-'


/**********************************************************************************************	
		Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory	= 1,
							@intLogErrorsToArchive 	= 1

IF @@ERROR != 0 
	BEGIN
		SET @intError = 10

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Encountered Unknown Problem.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
