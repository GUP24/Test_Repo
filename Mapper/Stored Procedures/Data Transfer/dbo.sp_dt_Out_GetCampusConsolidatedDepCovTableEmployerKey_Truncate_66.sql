CREATE procedure stage.sp_dt_Out_GetCampusConsolidatedDepCovTableEmployerKey_Truncate_66 
		(	
			@intEmployersId 	int,
			@intJobsId 			int,
			@intFileLoadLogID 	int
		)
			     
/******************************************************************
Purpose :   This will move the Dependent Coverage Information from Campus to this database
			It will
			1.  Deletes the Table that is going to be loaded
			2.  Load the Info from the Campus based on EmployersID
Inputs  :   EmployersID	@mapEmployersId 
			JobID		@mapJobsId 
		
Returns :   None
Authors :	Christopher Richards	Created
			Hung Bui				07/17/2001	1) Dropped LinkedServer
												2) Add LinkedServer
												3) Using variable names for ServerName, DatabaseName, UserName, and Password
			Christopher Richards	07/26/2001	Reads the Direction of the Load to grab the Source or Dest Server
												Changed the Delete statement of the mapperCampus Tables so that just
												the records for the mapEmployersID and mapJobs ID are Deleted
			Christopher Richards 	7/18/2002	4.5 Compatible 		
			Hung Bui				03/12/2003	5.0 Compatible 		
			
			Thuy Bui				10/28/2003	Added code to pull DependentCoverageProductOption data
			Nathan Johnson		03/16/2005	Modified
			Added 'DC.mapJobsID = @intJobsID' to the WHERE clause, for Concurrency.
			Also sdded code to delete from the Consolidated tables in Campus once 
			the data's been moved to Mapper.
			Nathan Johnson		03/25/2005	Modified
			Moved the code to clean out ConsolidatedPerCoverage into this proc, 
			because it needs to be here for the join if NoTermProdOpt=1.
			
			Thuy Bui				06/09/2005	6.6 Compatible 		
			Thuy Bui			06/21/2005	We need to use mapJobsID in a join because the Consolidated table
											can contain data for multiple jobs.
*******************************************************************/
AS
SET NOCOUNT ON
DECLARE	@intErrNo		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE @varSql		 	varchar(8000)	/* Store SQL string to execute */
DECLARE	@varLSPrefix	varchar(255)
DECLARE	@varReturn 		varchar(255)
DECLARE	@varProdOptJ	varchar(1000)
DECLARE	@varProdOptW	varchar(1000)
/* Get the Linked Server Information from mapJobs and mapServerAddresses*/
exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT
--Set the Defaults
SET	@varProdOptJ	= ''
SET	@varProdOptW 	= ''
EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'NoTermProdOpt', @varReturn OUTPUT
IF	ISNULL(@varReturn,0) = 1
	BEGIN
		SET	@varProdOptJ = '
							INNER JOIN ' + @varLSPrefix + '[ConsolidatedPerCoverage] PC ON	DC.mapJobsID 			= 	PC.mapJobsID
																						AND	DC.EmployersID 			= 	PC.EmployersID
																						AND	DC.PersonsCoverageID 	= 	PC.PersonsCoverageID
							INNER JOIN ' + @varLSPrefix + '[Products] PROD 				ON 	PC.EmployersID 			= 	PROD.EmployersID
																						AND	PC.ProductsID 			= 	PROD.ProductsID
							INNER JOIN ' + @varLSPrefix + '[Options] OPT 				ON 	PC.EmployersID 			= 	OPT.EmployersID
																						AND	PC.OptionsID 			= 	OPT.OptionsID
							'
		SET	@varProdOptW = '
							AND		(	
											PROD.ProductTerminationDate IS NULL
										OR	PROD.ProductTerminationDate > GetDate()
										OR	PROD.GrandFatherProductFlag = 1
									)
							AND		(
											OPT.OptionTerminationDate IS NULL
										OR	OPT.OptionTerminationDate > GETDATE()
										OR	OPT.GrandFatherOptionFlag = 1
									)
							'
	END
/* Delete the old records first */
TRUNCATE TABLE DependentCoverageCampus
/*
DELETE
FROM	DependentCoverageCampus
WHERE	[mapJobsID] = @intJobsID
*/
IF @@ERROR != 0 
	BEGIN
		SELECT @intErrNo = 1
		GOTO ERRHANDLER
	END
/* Insert the Persons Coverage Records from the Campus into the Clone (This Database) */
SELECT @varSql = '
	INSERT 	INTO [dbo].[DependentCoverageCampus]
			(
			[mapEmployersID],
			[mapJobsID],
			[mapFileLoadLogID],
			[DependentCoveragesID],
			[DependentsID],
			[PersonsCoverageID],
			[EmployersID],
			[ProductStartDate],
			[CoverageBeginDate],
			[CoverageChangeDate],
			[CoverageEndDate],
			[TerminationAssignmentDate],
			[PseudoSSN],
			[eeElectionTypeID],
			[eeEventID],
			[EventDate],
			[PCPName1],
			[PCPName2],
			[EstPCP1Patient],
			[EstPCP2Patient],
			[AssignmentDate],
			[OverageCoverageFlag],
			[PriorCoverageMonth],
			[ReasonID],
			[ReasonText],
			[EmployerKey],
			[DataChangeDate],
			[AuditLogonID],
			[eeCoverageLevelsID],
			[CarrierStartDate],
			[CarrierTerminationDate],
			[ProdOptCovTerminationDate]
			)
	Select 	
			DISTINCT ' + 
			CONVERT(varchar, @intEmployersID) + ',' + 
			CONVERT(varchar, @intJobsID) + ',' + 
			CONVERT(varchar, @intFileLoadLogID) + ',
			DC.[DependentCoveragesID],
			DC.[DependentsID],
			DC.[PersonsCoverageID],
			DC.[EmployersID],
			DC.[ProductStartDate],
			DC.[CoverageBeginDate],
			DC.[CoverageChangeDate],
			DC.[CoverageEndDate],
			DC.[TerminationAssignmentDate],
			DC.[PseudoSSN],
			DC.[eeElectionTypeID],
			DC.[eeEventID],
			DC.[EventDate],
			DC.[PCPName1],
			DC.[PCPName2],
			DC.[EstPCP1Patient],
			DC.[EstPCP2Patient],
			DC.[AssignmentDate],
			DC.[OverageCoverageFlag],
			DC.[PriorCoverageMonth],
			DC.[ReasonID],
			DC.[ReasonText],
			DC.[EmployerKey],
			DC.[DataChangeDate],
			DC.[AuditLogonID],
			DC.[eeCoverageLevelsID],
			DC.[CarrierStartDate],
			DC.[CarrierTerminationDate],
			DC.[ProdOptCovTerminationDate]
			'
SELECT @varSql = @varSql + ' 
	FROM 	' + @varLSPrefix + '[ConsolidatedDepCoverage] DC
			INNER JOIN ' + @varLSPrefix + '[Dependents] D 			ON 	D.EmployersID 			= 	DC.EmployersID
																	AND D.DependentsID 			= 	DC.DependentsID
			INNER JOIN ' + @varLSPrefix + '[Persons] P 				ON 	P.EmployersID 			= 	D.EmployersID
																	AND P.PersonsID 			= 	D.PersonsID
			INNER JOIN ' + @varLSPrefix + '[EmployersLocation] EL 	ON 	EL.EmployersID 			= 	P.EmployersID
																	AND EL.EmployersLocationID 	= 	P.EmployersLocationID
			INNER JOIN ' + @varLSPrefix + '[Employers] E 			ON 	EL.EmployersID 			= 	E.EmployersID
			' + @varProdOptJ + '
	WHERE 	D.IsBeneficiary != 4 
	AND 	E.EmployerKey = ''' + CONVERT(varchar, @intEmployersID) + '''
	AND		EL.LocationFlag = 0' + @varProdOptW
EXEC(@varSql)			
			
IF @@ERROR != 0 
	BEGIN
		SELECT @intErrNo = 2
		GOTO ERRHANDLER
	END
/**
Update the Psuedo SSN, and the PCP info
**/
UPDATE	DO
SET		PseudoSSN = 
			CASE 
				WHEN LEN(LTRIM(RTRIM(PseudoSSN))) = 0 THEN NULL
				ELSE PseudoSSN
			END,
		PCPName1 = 
			CASE 
				WHEN LEN(LTRIM(RTRIM(PCPName1))) = 0 THEN NULL
				ELSE PCPName1
			END,
		PCPName2 = 
			CASE 
				WHEN LEN(LTRIM(RTRIM(PCPName2))) = 0 THEN NULL
				ELSE PCPName2
			END
FROM	DependentCoverageCampus DO
WHERE	mapJobsID = @intJobsID
IF @@ERROR != 0 
	BEGIN
		SELECT @intErrNo = 3
		GOTO ERRHANDLER
	END
/*Delete the old records first */
TRUNCATE TABLE DependentCoverageProductOptionCampus
/*
DELETE
FROM	DependentCoverageProductOptionCampus
WHERE	[mapJobsID] = @intJobsID
*/
IF @@ERROR != 0 
	BEGIN
		SELECT @intErrNo = 4
		GOTO ERRHANDLER
	END
/* Insert the DependentCoverageProductOption Records from the Campus into the Clone (This Database) */
SELECT @varSql = '
		INSERT INTO [dbo].[DependentCoverageProductOptionCampus]
				(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[DependentsID],
				[DependentCoveragesID],
				[ProductsID],
				[OptionsID],
				[CoverageEndDate],
				[DepCovDataChangeDate],
				[DataChangeDate],
				[ChangeFlag]
				)
		SELECT 	' + 
				CONVERT(varchar, @intEmployersID) + ',' + 
				CONVERT(varchar, @intJobsID) + ',' + 
				CONVERT(varchar, @intFileLoadLogID) + ',
				DCPO.[DependentsID],
				DCPO.[DependentCoveragesID],
				DCPO.[ProductsID],
				DCPO.[OptionsID],
				DCPO.[CoverageEndDate],
				DCPO.[DepCovDataChangeDate],
				DCPO.[DataChangeDate],
				Null
				'
SELECT @varSql = @varSql + '
		FROM 	' + @varLSPrefix + '[DependentCoverageProductOption] DCPO
				INNER JOIN ' + @varLSPrefix + '[Dependents] 		AS D 	ON 	D.DependentsID 			= 	DCPO.DependentsID
				INNER JOIN ' + @varLSPrefix + '[Persons] 			AS P 	ON 	P.EmployersID 			= 	D.EmployersID
																			AND P.PersonsID 			= 	D.PersonsID
				INNER JOIN ' + @varLSPrefix + '[EmployersLocation] 	AS EL	ON 	EL.EmployersID 			= 	P.EmployersID
																			AND EL.EmployersLocationID 	= 	P.EmployersLocationID
				INNER JOIN ' + @varLSPrefix + '[Employers] 			AS E 	ON 	EL.EmployersID 			= 	E.EmployersID
		WHERE 	D.IsBeneficiary != 4 
		AND 	E.EmployerKey = ''' + CAST(@intEmployersID AS varchar) + '''
		AND		EL.LocationFlag = 0
		'
EXEC(@varSql)			
IF @@ERROR != 0 
	BEGIN
		SELECT @intErrNo = 5
		GOTO ERRHANDLER
	END
-- Delete from the Consolidated Tables in Campus once 
-- we're done moving the data into Mapper
SET @varSql = '	
	DELETE 
	FROM 	' + @varLSPrefix + '[ConsolidatedDepCoverage] 
	WHERE 	mapJobsID = ' + convert(varchar, @intJobsID)
	
EXEC(@varSql)
IF @@ERROR <> 0 
	BEGIN
		SELECT @intErrNo  = 6
		GOTO ERRHANDLER
	END
SET @varSql = '	
	DELETE 
	FROM 	' + @varLSPrefix + '[ConsolidatedPerCoverage] 
	WHERE 	mapJobsID = ' + convert(varchar, @intJobsID)
	
EXEC(@varSql)
IF @@ERROR <> 0 
	BEGIN
		SELECT @intErrNo  = 7
		GOTO ERRHANDLER
	END
RETURN
ERRHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)


	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intErrNo
			WHEN 1 THEN 'Error There was a Problem Deleting table DependentCoverageCampus.'
			WHEN 2 THEN 'Error There was a Problem Inserting record into table DependentCoverageCampus.'
			WHEN 3 THEN 'Error There was a Problem Updating the Psuedo SSN, and the PCP info.'
			WHEN 4 THEN 'Error There was a Problem Deleting table DependentCoverageProductOptionCampus.'
			WHEN 5 THEN 'Error There was a Problem Inserting record into table DependentCoverageProductOptionCampus.'
			WHEN 5 THEN 'Error There was a Problem Inserting record into table DependentCoverageProductOptionCampus.'
			WHEN 6 THEN 'Error There was a Problem Deleting record from table ConsolidatedDepCoverage.'
			WHEN 7 THEN 'Error There was a Problem Deleting record from table ConsolidatedPerCoverage.'
		END
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)
	RETURN

go
dba.stagetodbo
go
