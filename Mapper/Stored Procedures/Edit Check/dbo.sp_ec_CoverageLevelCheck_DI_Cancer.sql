SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_ec_CoverageLevelCheck_DI_Cancer    Script Date: 4/5/2002 10:25:39 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_CoverageLevelCheck_DI_Cancer]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_CoverageLevelCheck_DI_Cancer]
GO

CREATE PROCEDURE [dbo].[sp_ec_CoverageLevelCheck_DI_Cancer]
	@intEmployersID 		int,
	@intJobsID 				int,
	@varTableEC				varchar(255),
	@varTableDE				varchar(255),
	@varTableDC				varchar(255),
	@varFieldCoverageLevelID	varchar(255),
	@varFieldDependentRelationID	varchar(255),
	@dteMaxDate				datetime,
	@chrErrorType 			char(1) = Null,
	@intInternalReview 		int = Null,
	@intExternalReview 		int = Null

AS

SET NOCOUNT ON

DECLARE @intmapErrorCodesID 		int
DECLARE @iErrNo 			int
DECLARE @iInternalReviewDflt		int
DECLARE @iExternalReviewDflt		int

DECLARE @cErrorTypeDflt			char(1)
DECLARE @varSelect 			varchar(8000)
DECLARE @vcMsg 				varchar(1000)


DECLARE @inteeCoverageLevelsID 		int
DECLARE @varCoverageLevelDescription	varchar(100)
DECLARE @intIncludeSpouse		int
DECLARE @intIncludeChild		int
DECLARE @intIncludeAny			int
DECLARE @intTotalDependents		int
DECLARE @intMinimumDepCount		int

DECLARE @intPass			int

DECLARE	@varSQL				varchar(8000)
DECLARE	@varWhere			varchar(1000)
DECLARE @varWhereInclude		varchar(1000)

/*
	DECLARE @intEmployersID			int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 		= 54
	SET 	@intJobsID 			= 210

	DECLARE @varTableEC			varchar(255)
	DECLARE	@varTableDE			varchar(255)
	DECLARE @varTableDC			varchar(255)
	DECLARE	@varFieldCoverageLevelID	varchar(255)
	DECLARE @varFieldDependentRelationID	varchar(255)
	DECLARE @dteMaxDate			datetime

	SET	@varTableEC			= 'BAFFInEmployeeCoverage'
	SET	@varTableDE			= 'BAFFInDependents'
	SET	@varTableDC			= 'BAFFInDependentCoverage'
	SET	@varFieldCoverageLevelID	= 'CoverageLevelsID'
	SET	@varFieldDependentRelationID	= 'DependentRelationID'
	SET	@dteMaxDate			= GetDate()

	DECLARE @chrErrorType 			char(1)
	DECLARE @intInternalReview 		int
	DECLARE @intExternalReview 		int
*/

SET @varSQL = '
			DECLARE CoverageCursor CURSOR FAST_FORWARD FOR
			SELECT 	DISTINCT CEC.eeCoverageLevelsID, 
					CEC.CoverageLevelDescription, 
					CEC.IncludeSpouse, 
					CEC.IncludeChild, 
					CEC.IncludeAny, 
					CEC.TotalDependents, 
					CEC.MinimumDepCount
			FROM 	cameeCoverageLevels CEC
					INNER JOIN ' + @varTableEC + ' BPC ON CEC.eeCoverageLevelsID = BPC.' + @varFieldCoverageLevelID + '
					INNER JOIN camProducts PROD ON BPC.ProductsID = PROD.ProductsID
			WHERE	BPC.mapEmployersID = ' + CAST(@intEmployersID as varchar) + '
			AND		BPC.mapJobsID = ' + CAST(@intJobsID as varchar) + '
			AND	(BPC.mapEmployersID = 54
			AND	PROD.EmployerKey = ''20'')
			'
			
exec (@varSQL)
--Print @varSQL

SET @intPass = 0

OPEN CoverageCursor

FETCH NEXT FROM CoverageCursor INTO @inteeCoverageLevelsID, @varCoverageLevelDescription, @intIncludeSpouse, @intIncludeChild, @intIncludeAny, @intTotalDependents, @intMinimumDepCount

WHILE @@FETCH_STATUS = 0
BEGIN
	IF @intPass = 0
		BEGIN
			SET @intPass = 1
			CREATE TABLE #BadCoverages (RecordID int)
		END
	
	--Clear the Vars
	SET @varWhere 	= ''
	SET @varSQL	= ''
	SET @varWhereInclude = ''
	
	/******************************************
	*********   Build the Where Clause  *******
	******************************************/
	--Spouse
	IF @intIncludeSpouse = 1
		BEGIN
			SET @varWhere = @varWhere + ' AND CDR.RelationType != 2'
			SET @varWhereInclude = @varWhereInclude + ' AND CDR.RelationType = 2'
		END

	IF @intIncludeSpouse = 2
		BEGIN
			SET @varWhere = @varWhere + ' AND CDR.RelationType != 3'
			SET @varWhereInclude = @varWhereInclude + ' AND CDR.RelationType = 3'
		END

	IF @intIncludeSpouse = 3
		BEGIN
			SET @varWhere = @varWhere + ' AND CDR.RelationType NOT IN (2,3)'
			SET @varWhereInclude = @varWhereInclude + ' AND CDR.RelationType IN (2,3)'
		END
		
	--Child
	IF @intIncludeChild = 1
		BEGIN
			SET @varWhere = @varWhere + ' AND CDR.RelationType != 4'
			SET @varWhereInclude = @varWhereInclude + ' AND CDR.RelationType = 4'
		END

	IF @intIncludeChild = 2
		BEGIN
			SET @varWhere = @varWhere + ' AND CDR.RelationType != 5'
			SET @varWhereInclude = @varWhereInclude + ' AND CDR.RelationType = 5'
		END

	IF @intIncludeChild = 3
		BEGIN
			IF CHARINDEX('NOT IN',@varWhere ) > 0
				SET @varWhere = REPLACE(@varWhere, ')', ',4,5)')
			ELSE
				SET @varWhere = @varWhere + ' AND CDR.RelationType NOT IN (4,5)'

			IF CHARINDEX('Type IN',@varWhereInclude) > 0
				SET @varWhereInclude = REPLACE(@varWhereInclude, ')', ',4,5)')
			ELSE	
				SET @varWhereInclude = @varWhereInclude + ' AND CDR.RelationType IN (4,5)'
		END
	
	--Any
	IF @intIncludeAny = 1
		BEGIN
			IF CHARINDEX('NOT IN',@varWhere) > 0
				SET @varWhere = REPLACE(@varWhere, ')', ',2,4)')
			ELSE
				SET @varWhere = @varWhere + ' AND CDR.RelationType NOT IN (2,4)'

			IF CHARINDEX('Type IN',@varWhereInclude) > 0
				SET @varWhereInclude = REPLACE(@varWhereInclude, ')', ',2,4)')
			ELSE
				SET @varWhereInclude = @varWhereInclude + ' AND CDR.RelationType IN (2,4)'
		END

	IF @intIncludeAny = 2
		BEGIN
			IF CHARINDEX('NOT IN',@varWhere) > 0
				SET @varWhere = REPLACE(@varWhere, ')', ',3,5)')
			ELSE
				SET @varWhere = @varWhere + ' AND CDR.RelationType NOT IN (3,5)'

			IF CHARINDEX('Type IN',@varWhereInclude) > 0
				SET @varWhereInclude = REPLACE(@varWhereInclude, ')', ',3,5)')
			ELSE	
				SET @varWhereInclude = @varWhereInclude + ' AND CDR.RelationType IN (3,5)'
		END

	IF @intIncludeAny = 3
		BEGIN
			IF CHARINDEX('NOT IN',@varWhere) > 0
				SET @varWhere = REPLACE(@varWhere, ')', ',2,3,4,5)')
			ELSE
				SET @varWhere = @varWhere + ' AND CDR.RelationType NOT IN (2,3,4,5)'

			IF CHARINDEX('Type IN',@varWhereInclude) > 0
				SET @varWhereInclude = REPLACE(@varWhereInclude, ')', ',2,3,4,5)')
			ELSE
				SET @varWhereInclude = @varWhereInclude + ' AND CDR.RelationType IN (2,3,4,5)'
		END
	
	IF @intTotalDependents != 0
		BEGIN
			SET @varSQL =  	'
					INSERT 	INTO #BadCoverages
					SELECT	EC.RecordID
					FROM 	' + @varTableEC + ' EC
							INNER JOIN camProducts PROD ON EC.ProductsID = PROD.ProductsID
					WHERE	EC.mapEmployersID = ' + CAST(@intEmployersID as varchar) + '
					AND		EC.mapJobsID = ' + CAST(@intJobsID as varchar) + '
					AND		PROD.EmployerKey = ''20''
					AND		mapEmployersID = 54
					AND		EC.' + @varFieldCoverageLevelID  + ' = ' + CAST(@inteeCoverageLevelsID as varchar) + '
					AND		(EC.CoverageEndDate IS NULL OR EC.CoverageEndDate > ''' + CONVERT(varchar,@dteMaxDate,101) + ''')
					AND		(' + CAST(@intMinimumDepCount as varchar) + ' >
							(
							SELECT 	Count(DE.DependentsID)
							FROM 	' + @varTableDE + ' DE
									INNER JOIN cameeDependentRelation CDR ON DE.' + @varFieldDependentRelationID + ' = CAST(CDR.eeDependentRelationID as varchar)
							WHERE	DE.mapEmployersID = ' + CAST(@intEmployersID as varchar) + '
							AND		DE.mapJobsID = ' + CAST(@intJobsID as varchar) + '
							AND		DE.EmployeeSSN = EC.SSN
							AND		DE.IsBeneficiary IN (''2'',''3'') ' +
							@varWhereInclude + '
							)
						OR	' + CAST(@intTotalDependents as varchar) + ' <
							(
							SELECT 	Count(DE.DependentsID)
							FROM 	' + @varTableDE + ' DE
									INNER JOIN cameeDependentRelation CDR ON DE.' + @varFieldDependentRelationID + ' = CAST(CDR.eeDependentRelationID as varchar)
							WHERE	DE.mapEmployersID = ' + CAST(@intEmployersID as varchar) + '
							AND		DE.mapJobsID = ' + CAST(@intJobsID as varchar) + '
							AND		DE.EmployeeSSN = EC.SSN
							AND		DE.IsBeneficiary IN (''2'',''3'') ' +
							@varWhereInclude + '
							))
							'
		END

	--Print @varSQL
	--Print '---------------------------------------------------------------------------------------------'
	--Print ''
	EXEC (@varSQL)
	
	FETCH NEXT FROM CoverageCursor INTO @inteeCoverageLevelsID, @varCoverageLevelDescription, @intIncludeSpouse, @intIncludeChild, @intIncludeAny, @intTotalDependents, @intMinimumDepCount
END

CLOSE CoverageCursor

DEALLOCATE CoverageCursor


IF @intPass = 1
	BEGIN
		/*
		SELECT	*
		FROM	#BadCoverages
		*/

		SET @varSelect = '
					UPDATE	EC
					SET 	ErrorFlag = 1 
					FROM 	' + @varTableEC + ' EC
							INNER JOIN #BadCoverages BC ON EC.RecordID = BC.RecordID
					WHERE 	EC.mapEmployersID = ' + CAST(@intEmployersID AS VARCHAR) + '
					AND  	EC.mapJobsID = ' + CAST(@intJobsID AS VARCHAR) + '
					AND		(ERRORFLAG = 0 OR ERRORFLAG IS NULL)
					'

		--PRINT (@varSelect)
		EXEC(@varSelect)

		IF @@ERROR != 0
			BEGIN
				SET @iErrNo = 1

				GOTO ERRORHANDLER
			END

		--Error Logging 
		SELECT	@intmapErrorCodesID = mapErrorCodesID,
				@cErrorTypeDflt = ErrorTypeDefault,
				@iInternalReviewDflt = InternalReviewDefault,
				@iExternalReviewDflt = ExternalReviewDefault
		FROM 	mapErrorCodes
		WHERE 	LOWER(rtrim(ltrim(StoredProcedure))) = 'sp_ec_coveragelevelcheck'

		SET @chrErrorType = ISNULL(@chrErrorType, ISNULL(@cErrorTypeDflt, ''))
		SET @intInternalReview = ISNULL(@intInternalReview, ISNULL(@iInternalReviewDflt, ''))
		SET @intExternalReview = ISNULL(@intExternalReview, ISNULL(@iExternalReviewDflt, ''))

		SET @varSelect = '
					INSERT 	INTO mapErrors 
					SELECT 	' +  CONVERT(VARCHAR(20), @intJobsID) + ', ' + CONVERT(VARCHAR(20), @intmapErrorCodesID) + ', EC.RecordID, ''ProductsID'', ''' + @varTableEC + ''', Null, ''' +
							@chrErrorType + ''', ' + CONVERT(varchar(10), @intInternalReview) + ', ' + CONVERT(varchar(10), @intExternalReview) + '
					FROM 	' + @varTableEC + ' EC
							INNER JOIN #BadCoverages BC ON EC.RecordID = BC.RecordID
					WHERE  	mapEmployersID = ' + CAST(@intEmployersID AS VARCHAR) + '
					AND  	mapJobsID = ' + CAST(@intJobsID AS VARCHAR)

		--PRINT @varSelect
		EXEC(@varSelect)

		IF @@ERROR != 0
			BEGIN
				SET @iErrNo = 2

				GOTO ERRORHANDLER
			END

		DROP TABLE #BadCoverages
	END


RETURN
	

ERRORHANDLER:
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'sp_ec_codecheck_coveragelevelsid_DI_Cancer :: Cannot update ErrorFlag using SQL statement ' + char(13) + @varSelect

			WHEN 2 THEN 'sp_ec_codecheck_coveragelevelsid_DI_Cancer :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN


GO	
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

