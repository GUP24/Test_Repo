if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[DE_Rollover_CoverageLevelCheck]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[DE_Rollover_CoverageLevelCheck]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

CREATE Procedure dbo.DE_Rollover_CoverageLevelCheck 
	@EmployersID int,
	@AdministrationID int
AS

-- Begin test data
--DECLARE	@EmployersID int,@AdministrationID int
--SELECT	@EmployersID = 24,@AdministrationID = 94
-- End test data

/*************************************************************************************
Year End RollOver - Reporting 

Carlis Knight	1/10/2006	Convert to data extract
***************************************************************************************/

SET NOCOUNT ON

DECLARE @inteeCoverageLevelsID 		int
DECLARE @varCoverageLevelDescription	varchar(100)
DECLARE @intIncludeSpouse		int
DECLARE @intIncludeChild		int
DECLARE @intIncludeAny			int
DECLARE @intTotalDependents		int
DECLARE @intMinimumDepCount		int
DECLARE	@RecordPosition			int
DECLARE	@RecordCount			int
DECLARE @dteMaxDate			smalldatetime

SET	@dteMaxDate = CONVERT(varchar,getdate(),101)

CREATE TABLE #Coverage(
	eeCoverageLevelsID int,
	CoverageLevelDescription varchar(100),
	IncludeSpouse int,
	IncludeChild int,
	IncludeAny int,
	TotalDependents int,
	MinimumDepCount int,
	RecordPosition int identity(1,1))

CREATE TABLE #BadCoverages (
	PersonsCoverageID int
	)

DECLARE @RelationType TABLE (
	RelationType tinyint)

/****************************************************************************
--Select Coverage Level from the eeCoverageLevel Table and the 
	PersonCoverage Table (This lets us know what Coverage Levels we are using
****************************************************************************/	
INSERT 	INTO #Coverage
SELECT 	DISTINCT CEC.eeCoverageLevelsID, 
	CEC.CoverageLevelDescription, 
	CEC.IncludeSpouse, 
	CEC.IncludeChild, 
	CEC.IncludeAny, 
	CEC.TotalDependents, 
	CEC.MinimumDepCount
FROM 	eeCoverageLevels CEC
	INNER JOIN PersonCoverage BPC ON CEC.eeCoverageLevelsID = BPC.eeCoverageLevelsID
	INNER JOIN Persons p on BPC.PersonsID = p.PersonsID
	INNER JOIN EmployersLocation el ON p.EmployersLocationID = el.EmployersLocationID
	INNER JOIN EmpLocationAdmin ela ON el.EmployersLocationID = ela.EmployersLocationID
WHERE	BPC.EmployersID = @EmployersID
	AND ela.AdministrationID = @AdministrationID
ORDER BY CEC.eeCoverageLevelsID

SELECT	@RecordCount = count(*), @RecordPosition = 1
FROM	#Coverage

WHILE (@RecordPosition <= @RecordCount)
   BEGIN
	SELECT	@inteeCoverageLevelsID = eeCoverageLevelsID, @varCoverageLevelDescription = CoverageLevelDescription, 
		@intIncludeSpouse = IncludeSpouse, @intIncludeChild = IncludeChild, @intIncludeAny = IncludeAny, 
		@intTotalDependents = TotalDependents, @intMinimumDepCount = MinimumDepCount
	FROM	#Coverage
	WHERE	RecordPosition = @RecordPosition

	
	--******************************************************************************--
	--*******   Populate table variable with information for the Where Clause  *****--
	--******************************************************************************--
	
	If (@intIncludeAny = 3)
		BEGIN
			INSERT INTO @RelationType Values(2)
			INSERT INTO @RelationType Values(3)
			INSERT INTO @RelationType Values(4)
			INSERT INTO @RelationType Values(5)
		END
	Else If (@intIncludeAny = 2)
		BEGIN
			INSERT INTO @RelationType Values(3)
			INSERT INTO @RelationType Values(5)
		
			If (@intIncludeSpouse = 1 OR @intIncludeSpouse = 3)
				INSERT INTO @RelationType Values(2)

			If (@intIncludeChild = 1 OR @intIncludeChild = 3)
				INSERT INTO @RelationType Values(4)
		END
	Else If (@intIncludeAny = 1)
		BEGIN
			INSERT INTO @RelationType Values(2)
			INSERT INTO @RelationType Values(4)
		
			If (@intIncludeSpouse = 2 OR @intIncludeSpouse = 3)
				INSERT INTO @RelationType Values(3)

			If (@intIncludeChild = 2 OR @intIncludeChild = 3)
				INSERT INTO @RelationType Values(5)
		END
	Else
		BEGIN
			If (@intIncludeSpouse = 3)
				BEGIN
					INSERT INTO @RelationType Values(2)
					INSERT INTO @RelationType Values(3)
				END
			Else If (@intIncludeSpouse = 2)
				INSERT INTO @RelationType Values(3)
			Else If (@intIncludeSpouse = 1)
				INSERT INTO @RelationType Values(2)

			If (@intIncludeChild = 3)
				BEGIN
					INSERT INTO @RelationType Values(4)
					INSERT INTO @RelationType Values(5)
				END
			Else If (@intIncludeChild = 2)
				INSERT INTO @RelationType Values(5)
			Else If (@intIncludeChild = 1)
				INSERT INTO @RelationType Values(4)

		END
	
	If Exists (SELECT * FROM @RelationType)
		BEGIN
			INSERT INTO #BadCoverages
			SELECT	EC.PersonsCoverageID
			FROM 	PersonCoverage EC 
			WHERE	EC.EmployersID = @EmployersID 
				AND	EC.eeCoverageLevelsID = @inteeCoverageLevelsID
				AND 	(EC.CoverageEndDate IS NULL OR EC.CoverageEndDate > CONVERT(varchar,@dteMaxDate,101)) 
				AND 	(Exists 
					(
					SELECT *
					FROM Dependents  DE 
						INNER JOIN DependentCoverage DC ON DE.DependentsID = DC.DependentsID
						INNER JOIN eeDependentRelation CDR ON DE.eeDependentRelationID = CDR.eeDependentRelationID
					WHERE	DC.PersonsCoverageID = EC.PersonsCoverageID
					AND	(DC.CoverageEndDate IS NULL OR DC.CoverageEndDate > CONVERT(varchar,@dteMaxDate, 101)) 
					AND	CDR.RelationType NOT IN (SELECT RelationType FROM @RelationType)
					)
				OR	(
					SELECT Count(DC.PersonsCoverageID) 
					FROM Dependents DE 
						INNER JOIN DependentCoverage DC ON DE.DependentsID = DC.DependentsID 
						INNER JOIN eeDependentRelation CDR ON DE.eeDependentRelationID = CDR.eeDependentRelationID 
					WHERE	DC.PersonsCoverageID = EC.PersonsCoverageID
					AND	(DC.CoverageEndDate IS NULL OR DC.CoverageEndDate > CONVERT(varchar,@dteMaxDate, 101))
					AND	CDR.RelationType IN (SELECT RelationType FROM @RelationType)
					) NOT BETWEEN @intMinimumDepCount AND @intTotalDependents)
		END
	ELSE
		BEGIN
			INSERT INTO #BadCoverages
			SELECT	EC.PersonsCoverageID
			FROM 	PersonCoverage EC 
			WHERE	EC.EmployersID = @EmployersID 
				AND	EC.eeCoverageLevelsID = @inteeCoverageLevelsID
				AND	(EC.CoverageEndDate IS NULL OR EC.CoverageEndDate > CONVERT(varchar,@dteMaxDate,101)) 
				AND Exists 
					(
					SELECT 	* 
					FROM	DependentCoverage DC 
					WHERE 	DC.PersonsCoverageID = EC.PersonsCoverageID
						AND (DC.CoverageEndDate IS NULL OR DC.CoverageEndDate > CONVERT(varchar,@dteMaxDate, 101)) 
					)

		END

	DELETE @RelationType 

	SET @RecordPosition = @RecordPosition + 1

   END

SELECT 	EL.[Name], P.SSN, P.Firstname, P.Lastname, PROD.Productname, OPT.OptionName, 
	CLD.CoverageLevelDescription, PC.CoverageBeginDate, PC.CoverageChangeDate, PC.CoverageEndDate, 
	PC.eeEventID, PC.EventDate, PC.AuditLogonID AS PersonCoverageAuditLogonID, 
	PC.DataChangeDate AS PersonCoverageDataChangeDate, D.Firstname, D.Lastname, DR.RelationshipName, 
	DC.CoverageBeginDate, DC.CoverageChangeDate, DC.CoverageEndDate, DC.eeEventID, DC.EventDate, 
	DC.AuditLogonID AS DependentCoverageAuditLogonID, 
	DC.DataChangeDate AS DependentCoverageDataChangeDate
FROM 	Persons P
	INNER	JOIN EmployersLocation EL ON P.EmployersLocationID = EL.EmployersLocationID
	INNER 	JOIN PersonCoverage PC ON P.PersonsID = PC.PersonsID
	INNER 	JOIN #BadCoverages BC ON PC.PersonsCoverageID = BC.PersonsCoverageID
	INNER 	JOIN Products PROD ON PC.ProductsID = PROD.ProductsID
	INNER 	JOIN Options OPT ON PC.OptionsID = OPT.OptionsID
	INNER 	JOIN eeCoverageLevels CLD ON PC.eeCoverageLevelsID = CLD.eeCoverageLevelsID
	LEFT 	JOIN (	Dependents D
			LEFT	JOIN eeDependentRelation DR ON D.eeDependentRelationID = DR.eeDependentRelationID
			
			)  ON P.PersonsID = D.PersonsID
	LEFT 	JOIN DependentCoverage DC ON D.DependentsID = DC.DependentsID
		AND	PC.PersonsCoverageID = DC.PersonsCoverageID
ORDER BY EL.[Name], P.Lastname, P.Firstname, P.SSN, DR.RelationshipName, D.Lastname, D.Firstname

DROP TABLE #BadCoverages
DROP TABLE #Coverage






