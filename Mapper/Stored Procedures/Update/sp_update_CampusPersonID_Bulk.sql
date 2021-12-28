
CREATE PROCEDURE [eeMapper].[sp_update_CampusPersonID_Bulk]
	@intJobsID	int

/******************************************************************
Purpose :   This stored procedure will update the CampusPersonID 
			field in Persons, PersonCoverage, and Dependents table
			for records that have PersonsID equal to old PersonsID

Inputs  :	@intJobsID	

Returns :   NONE

Authors :	Thuy Bui	Created		02/06/2005
*******************************************************************/

AS

DECLARE @vcMsg	varchar(255)

SET NOCOUNT ON

DECLARE @intErrNo		int


/*
DECLARE	@intJobsID	int

SET		@intJobsID	= xxx
*/


BEGIN TRANSACTION Update_CampusPersonID_Trans

-- Update AppPersonCoverage50 table
UPDATE	tn
SET		[CampusPersonsID] = P.[CampusPersonsID]
FROM	AppPersonCoverage50 AS tn
		INNER JOIN Persons50 AS P	ON	P.[mapJobsID]		=	tn.[mapJobsID]
									AND	P.[PersonsID]		=	tn.[PersonsID]
									AND	P.[CampusPersonsID]	IS 	NOT NULL
									AND	ISNULL(P.[CampusPersonsID], '')  !=  ISNULL(tn.[CampusPersonsID], '') 
WHERE	tn.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intErrNo = 2

		GOTO ErrorHandler
	END
		

-- Update PendingPersCoverage50 table
UPDATE	tn
SET		[CampusPersonsID] = P.[CampusPersonsID]
FROM	PendingPersCoverage50 AS tn
		INNER JOIN Persons50 AS P	ON	P.[mapJobsID]		=	tn.[mapJobsID]
									AND	P.[PersonsID]		=	tn.[PersonsID]
									AND	P.[CampusPersonsID]	IS 	NOT NULL
									AND	ISNULL(P.[CampusPersonsID], '')  !=  ISNULL(tn.[CampusPersonsID], '') 
WHERE	tn.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intErrNo = 3

		GOTO ErrorHandler
	END


-- Update Dependents50 table
UPDATE	tn
SET		[CampusPersonsID] = P.[CampusPersonsID]
FROM	Dependents50 AS tn
		INNER JOIN Persons50 AS P	ON	P.[mapJobsID]		=	tn.[mapJobsID]
									AND	P.[PersonsID]		=	tn.[PersonsID]
									AND	P.[CampusPersonsID]	IS 	NOT NULL
									AND	ISNULL(P.[CampusPersonsID], '')  !=  ISNULL(tn.[CampusPersonsID], '') 
WHERE	tn.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intErrNo = 4

		GOTO ErrorHandler
	END


-- Update PersonCOBCoverage50 table
UPDATE	tn
SET		[CampusPersonsID] = P.[CampusPersonsID]
FROM	PersonCOBCoverage50 AS tn
		INNER JOIN Persons50 AS P	ON	P.[mapJobsID]		=	tn.[mapJobsID]
									AND	P.[PersonsID]		=	tn.[PersonsID]
									AND	P.[CampusPersonsID]	IS 	NOT NULL
									AND	ISNULL(P.[CampusPersonsID], '')  !=  ISNULL(tn.[CampusPersonsID], '') 
WHERE	tn.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intErrNo = 5

		GOTO ErrorHandler
	END


-- Update PersonInfoValue50 table
UPDATE	tn
SET		[CampusPersonsID] = P.[CampusPersonsID]
FROM	PersonInfoValue50 AS tn
		INNER JOIN Persons50 AS P	ON	P.[mapJobsID]		=	tn.[mapJobsID]
									AND	P.[PersonsID]		=	tn.[PersonsID]
									AND	P.[CampusPersonsID]	IS 	NOT NULL
									AND	ISNULL(P.[CampusPersonsID], '')  !=  ISNULL(tn.[CampusPersonsID], '') 
WHERE	tn.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intErrNo = 6

		GOTO ErrorHandler
	END


-- Update PersonOrgDateValue50 table
UPDATE	tn
SET		[CampusPersonsID] = P.[CampusPersonsID]
FROM	PersonOrgDateValue50 AS tn
		INNER JOIN Persons50 AS P	ON	P.[mapJobsID]		=	tn.[mapJobsID]
									AND	P.[PersonsID]		=	tn.[PersonsID]
									AND	P.[CampusPersonsID]	IS 	NOT NULL
									AND	ISNULL(P.[CampusPersonsID], '')  !=  ISNULL(tn.[CampusPersonsID], '') 
WHERE	tn.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intErrNo = 7

		GOTO ErrorHandler
	END


-- Update PersonOrgValue50 table
UPDATE	tn
SET		[CampusPersonsID] = P.[CampusPersonsID]
FROM	PersonOrgValue50 AS tn
		INNER JOIN Persons50 AS P	ON	P.[mapJobsID]		=	tn.[mapJobsID]
									AND	P.[PersonsID]		=	tn.[PersonsID]
									AND	P.[CampusPersonsID]	IS 	NOT NULL
									AND	ISNULL(P.[CampusPersonsID], '')  !=  ISNULL(tn.[CampusPersonsID], '') 
WHERE	tn.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intErrNo = 8

		GOTO ErrorHandler
	END


-- Update PersonSalaryIllustration50 table
UPDATE	tn
SET		[CampusPersonsID] = P.[CampusPersonsID]
FROM	PersonSalaryIllustration50 AS tn
		INNER JOIN Persons50 AS P	ON	P.[mapJobsID]		=	tn.[mapJobsID]
									AND	P.[PersonsID]		=	tn.[PersonsID]
									AND	P.[CampusPersonsID]	IS 	NOT NULL
									AND	ISNULL(P.[CampusPersonsID], '')  !=  ISNULL(tn.[CampusPersonsID], '') 
WHERE	tn.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intErrNo = 9

		GOTO ErrorHandler
	END


-- Update PersonSalaryValue50 table
UPDATE	tn
SET		[CampusPersonsID] = P.[CampusPersonsID]
FROM	PersonSalaryValue50 AS tn
		INNER JOIN Persons50 AS P	ON	P.[mapJobsID]		=	tn.[mapJobsID]
									AND	P.[PersonsID]		=	tn.[PersonsID]
									AND	P.[CampusPersonsID]	IS 	NOT NULL
									AND	ISNULL(P.[CampusPersonsID], '')  !=  ISNULL(tn.[CampusPersonsID], '') 
WHERE	tn.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intErrNo = 10

		GOTO ErrorHandler
	END


-- Update BeneficiaryCoveragePercents50 table
UPDATE	tn
SET		[CampusPersonsID] = P.[CampusPersonsID]
FROM	BeneficiaryCoveragePercents50 AS tn
		INNER JOIN Persons50 AS P	ON	P.[mapJobsID]		=	tn.[mapJobsID]
									AND	P.[PersonsID]		=	tn.[PersonsID]
									AND	P.[CampusPersonsID]	IS 	NOT NULL
									AND	ISNULL(P.[CampusPersonsID], '')  !=  ISNULL(tn.[CampusPersonsID], '') 
WHERE	tn.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intErrNo = 11

		GOTO ErrorHandler
	END


-- Update PersonAdditionalInfo50 table
UPDATE	tn
SET		[CampusPersonsID] = P.[CampusPersonsID]
FROM	PersonAdditionalInfo50 AS tn
		INNER JOIN Persons50 AS P	ON	P.[mapJobsID]		=	tn.[mapJobsID]
									AND	P.[PersonsID]		=	tn.[PersonsID]
									AND	P.[CampusPersonsID]	IS 	NOT NULL
									AND	ISNULL(P.[CampusPersonsID], '')  !=  ISNULL(tn.[CampusPersonsID], '') 
WHERE	tn.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intErrNo = 12

		GOTO ErrorHandler
	END


-- Update DependentCOBCoverage50 table
UPDATE	tn
SET		[CampusPersonsID] = P.[CampusPersonsID]
FROM	DependentCOBCoverage50 AS tn
		INNER JOIN Persons50 AS P	ON	P.[mapJobsID]		=	tn.[mapJobsID]
									AND	P.[PersonsID]		=	tn.[PersonsID]
									AND	P.[CampusPersonsID]	IS 	NOT NULL
									AND	ISNULL(P.[CampusPersonsID], '')  !=  ISNULL(tn.[CampusPersonsID], '') 
WHERE	tn.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intErrNo = 13

		GOTO ErrorHandler
	END


-- Update PersonsLevelCoverage50 table
UPDATE	tn
SET		[CampusPersonsID] = P.[CampusPersonsID]
FROM	PersonsLevelCoverage50 AS tn
		INNER JOIN Persons50 AS P	ON	P.[mapJobsID]		=	tn.[mapJobsID]
									AND	P.[PersonsID]		=	tn.[PersonsID]
									AND	P.[CampusPersonsID]	IS 	NOT NULL
									AND	ISNULL(P.[CampusPersonsID], '')  !=  ISNULL(tn.[CampusPersonsID], '') 
WHERE	tn.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intErrNo = 14

		GOTO ErrorHandler
	END


-- Update NextYearSalaries50 table
UPDATE	tn
SET		[CampusPersonsID] = P.[CampusPersonsID]
FROM	NextYearSalaries50 AS tn
		INNER JOIN Persons50 AS P	ON	P.[mapJobsID]		=	tn.[mapJobsID]
									AND	P.[PersonsID]		=	tn.[PersonsID]
									AND	P.[CampusPersonsID]	IS 	NOT NULL
									AND	ISNULL(P.[CampusPersonsID], '')  !=  ISNULL(tn.[CampusPersonsID], '') 
WHERE	tn.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intErrNo = 15

		GOTO ErrorHandler
	END


COMMIT TRANSACTION Update_CampusPersonID_Trans


RETURN


ERRORHANDLER:
	SELECT @vcMsg =
		CASE @intErrNo
			WHEN 1 THEN "Cannot update CampusPersonsID for Persons50 table."

			WHEN 2 THEN "Cannot update CampusPersonsID for AppPersonCoverage50 table."

			WHEN 3 THEN "Cannot update CampusPersonsID for PendingPersCoverage50 table."

			WHEN 4 THEN "Cannot update CampusPersonsID for Dependents50 table."

			WHEN 5 THEN "Cannot update CampusPersonsID for PersonCOBCoverage50 table."

			WHEN 6 THEN "Cannot update CampusPersonsID for PersonInfoValue50 table."

			WHEN 7 THEN "Cannot update CampusPersonsID for PersonOrgDateValue50 table."

			WHEN 8 THEN "Cannot update CampusPersonsID for PersonOrgValue50 table."

			WHEN 9 THEN "Cannot update CampusPersonsID for PersonSalaryIllustration50 table."

			WHEN 10 THEN "Cannot update CampusPersonsID for PersonSalaryValue50 table."

			WHEN 11 THEN "Cannot update CampusPersonsID for BeneficiaryCoveragePercents50 table."

			WHEN 12 THEN "Cannot update CampusPersonsID for PersonAdditionalInfo50 table."

			WHEN 13 THEN "Cannot update CampusPersonsID for DependentCOBCoverage50 table."

			WHEN 14 THEN "Cannot update CampusPersonsID for PersonsLevelCoverage50 table."

			WHEN 15 THEN "Cannot update CampusPersonsID for NextYearSalaries50 table."

			ELSE "Unknown error occured."
		END

	ROLLBACK TRANSACTION Update_CampusPersonID_Trans

	RAISERROR(@vcMsg, 16, 1)

	RETURN





go
dba.stagetodbo
go
