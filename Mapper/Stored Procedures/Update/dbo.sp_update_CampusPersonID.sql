SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_update_CampusPersonID    Script Date: 4/5/2002 10:25:45 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_update_CampusPersonID]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_update_CampusPersonID]
GO

CREATE PROCEDURE [dbo].[sp_update_CampusPersonID]
	@intOldID	int,
	@intNewID	int

/******************************************************************
Purpose :   This stored procedure will update the CampusPersonID 
			field in Persons, PersonCoverage, and Dependents table
			for records that have PersonsID equal to old PersonsID

Inputs  :	@intOldPersonID	original Mapper PersonsID
			@intNewPersonID	the new PersonsID that was just inserted into Campus

Returns :   NONE

Authors :	Hung Bui	08/01/2001	Created
			Hung Bui	06/03/2002	Changed code for 4.0
			Hung Bui	07/18/2002	Changed code for 4.5
			Hung Bui	03/20/2003	Changed code for 5.0
			Hung Bui	04/01/2003	Added code for PersonsLevelCoverage50 table
			Thuy Bui	09/19/2003	Added NextYearSalaries50
			Thuy Bui	02/21/2006	Update ChangeFlag to 'I'
			Thuy Bui	07/17/2006	Added code to call sp_br_PERA_New_Hire
*******************************************************************/

AS

DECLARE @vcMsg	varchar(255)

SET NOCOUNT ON

DECLARE @intErrNo		int

BEGIN TRANSACTION Update_CampusPersonID_Trans

-- Update Persons50 table
UPDATE	Persons50
SET		CampusPersonsID = @intNewID,
		ChangeFlag = 'I'
WHERE	PersonsID = @intOldID

IF @@ERROR != 0 
	BEGIN
		SET @intErrNo = 1

		GOTO ErrorHandler
	END
		

-- Update AppPersonCoverage50 table
UPDATE	AppPersonCoverage50
SET		CampusPersonsID = @intNewID
WHERE	PersonsID = @intOldID

IF @@ERROR != 0 
	BEGIN
		SET @intErrNo = 2

		GOTO ErrorHandler
	END
		

-- Update PendingPersCoverage50 table
UPDATE	PPC
SET		CampusPersonsID = @intNewID
FROM	PendingPersCoverage50 AS PPC
			INNER JOIN AppPersonCoverage50 AS APC ON APC.PersonsCoverageID = PPC.PersonsCoverageID
				AND APC.PersonsID = PPC.PersonsID
WHERE	PPC.PersonsID = @intOldID

IF @@ERROR != 0 
	BEGIN
		SET @intErrNo = 3

		GOTO ErrorHandler
	END


-- Update Dependents50 table
UPDATE	Dependents50
SET		CampusPersonsID = @intNewID
WHERE	PersonsID = @intOldID

IF @@ERROR != 0 
	BEGIN
		SET @intErrNo = 4

		GOTO ErrorHandler
	END


-- Update PersonCOBCoverage50 table
UPDATE	PersonCOBCoverage50
SET		CampusPersonsID = @intNewID
WHERE	PersonsID = @intOldID

IF @@ERROR != 0 
	BEGIN
		SET @intErrNo = 5

		GOTO ErrorHandler
	END


-- Update PersonInfoValue50 table
UPDATE	PersonInfoValue50
SET		CampusPersonsID = @intNewID
WHERE	PersonsID = @intOldID

IF @@ERROR != 0 
	BEGIN
		SET @intErrNo = 6

		GOTO ErrorHandler
	END


-- Update PersonOrgDateValue50 table
UPDATE	PersonOrgDateValue50
SET		CampusPersonsID = @intNewID
WHERE	PersonsID = @intOldID

IF @@ERROR != 0 
	BEGIN
		SET @intErrNo = 7

		GOTO ErrorHandler
	END


-- Update PersonOrgValue50 table
UPDATE	PersonOrgValue50
SET		CampusPersonsID = @intNewID
WHERE	PersonsID = @intOldID

IF @@ERROR != 0 
	BEGIN
		SET @intErrNo = 8

		GOTO ErrorHandler
	END


-- Update PersonSalaryIllustration50 table
UPDATE	PersonSalaryIllustration50
SET		CampusPersonsID = @intNewID
WHERE	PersonsID = @intOldID

IF @@ERROR != 0 
	BEGIN
		SET @intErrNo = 9

		GOTO ErrorHandler
	END


-- Update PersonSalaryValue50 table
UPDATE	PersonSalaryValue50
SET		CampusPersonsID = @intNewID
WHERE	PersonsID = @intOldID

IF @@ERROR != 0 
	BEGIN
		SET @intErrNo = 10

		GOTO ErrorHandler
	END


-- Update BeneficiaryCoveragePercents50 table
UPDATE	BeneficiaryCoveragePercents50
SET		CampusPersonsID = @intNewID
WHERE	PersonsID = @intOldID

IF @@ERROR != 0 
	BEGIN
		SET @intErrNo = 11

		GOTO ErrorHandler
	END


-- Update PersonAdditionalInfo50 table
UPDATE	PersonAdditionalInfo50
SET		CampusPersonsID = @intNewID
WHERE	PersonsID = @intOldID

IF @@ERROR != 0 
	BEGIN
		SET @intErrNo = 12

		GOTO ErrorHandler
	END


-- Update DependentCOBCoverage50 table
UPDATE	DependentCOBCoverage50
SET		CampusPersonsID = @intNewID
WHERE	PersonsID = @intOldID

IF @@ERROR != 0 
	BEGIN
		SET @intErrNo = 13

		GOTO ErrorHandler
	END


-- Update PersonsLevelCoverage50 table
UPDATE	PersonsLevelCoverage50
SET		CampusPersonsID = @intNewID
WHERE	PersonsID = @intOldID

IF @@ERROR != 0 
	BEGIN
		SET @intErrNo = 14

		GOTO ErrorHandler
	END


-- Update NextYearSalaries50 table
UPDATE	NextYearSalaries50
SET		CampusPersonsID = @intNewID
WHERE	PersonsID = @intOldID

IF @@ERROR != 0 
	BEGIN
		SET @intErrNo = 15

		GOTO ErrorHandler
	END


COMMIT TRANSACTION Update_CampusPersonID_Trans


DECLARE	@intEmployersID as int,
		@intJobsID 		as int

DECLARE	@varSQL				as varchar(8000),
		@vcInitialUserName	as varchar(255)
		
DECLARE @varLSServerName		varchar(255)
DECLARE @varLSDatabaseName		varchar(255)
DECLARE @intLSCurrentDatabase	int
DECLARE @intLSServerAddressesID	int


SELECT	@intEmployersID		=	[mapEmployersID],
		@intJobsID 			=	[mapJobsID],
		@vcInitialUserName	=	[InitialUserName]
FROM	Persons50
WHERE	[PersonsID] = @intOldID


IF @@ERROR != 0 
	BEGIN
		SET		@intErrNo = 16
		GOTO 	ERRORHANDLER
	END


/*
		Only do this for CO PERA
*/
IF @intEmployersID = 68
	BEGIN
		/*************************************************************************
		LINKED SERVER
		Get the Linked Server Info and Link the Server
		Get the Prefix to append to the TableName in the rest of this sp
		*************************************************************************/
		exec sp_Util_AddLinkServer  @intJobsID, DEFAULT, @varLSServerName OUTPUT, @varLSDatabaseName OUTPUT, @intLSCurrentDatabase OUTPUT, @intLSServerAddressesID OUTPUT

		IF @@ERROR != 0 
			BEGIN
				SET		@intErrNo = 17
				GOTO 	ERRORHANDLER
			END


		SET @varSQL = 
			'
			EXEC	[dbo].[Stp_UpdateUserNamePasswordForPersons] ' + CAST(@intNewID AS varchar) + ', -99, ''' + @vcInitialUserName + ''', '''', 0
			'

		INSERT 	INTO mapExecuteStatements (mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
		VALUES 	(@intEmployersID, @intJobsID, @intLSServerAddressesID, @varSQL, 0)


		IF @@ERROR != 0 
			BEGIN
				SET		@intErrNo = 18
				GOTO 	ERRORHANDLER
			END
	END
	

RETURN


ERRORHANDLER:
	SELECT @vcMsg =
		CASE @intErrNo
			WHEN 1 THEN 'Cannot update CampusPersonsID for Persons50 table.'

			WHEN 2 THEN 'Cannot update CampusPersonsID for AppPersonCoverage50 table.'

			WHEN 3 THEN 'Cannot update CampusPersonsID for PendingPersCoverage50 table.'

			WHEN 4 THEN 'Cannot update CampusPersonsID for Dependents50 table.'

			WHEN 5 THEN 'Cannot update CampusPersonsID for PersonCOBCoverage50 table.'

			WHEN 6 THEN 'Cannot update CampusPersonsID for PersonInfoValue50 table.'

			WHEN 7 THEN 'Cannot update CampusPersonsID for PersonOrgDateValue50 table.'

			WHEN 8 THEN 'Cannot update CampusPersonsID for PersonOrgValue50 table.'

			WHEN 9 THEN 'Cannot update CampusPersonsID for PersonSalaryIllustration50 table.'

			WHEN 10 THEN 'Cannot update CampusPersonsID for PersonSalaryValue50 table.'

			WHEN 11 THEN 'Cannot update CampusPersonsID for BeneficiaryCoveragePercents50 table.'

			WHEN 12 THEN 'Cannot update CampusPersonsID for PersonAdditionalInfo50 table.'

			WHEN 13 THEN 'Cannot update CampusPersonsID for DependentCOBCoverage50 table.'

			WHEN 14 THEN 'Cannot update CampusPersonsID for PersonsLevelCoverage50 table.'

			WHEN 15 THEN 'Cannot update CampusPersonsID for NextYearSalaries50 table.'

			WHEN 16 THEN 'Cannot get Persons information.'

			WHEN 17 THEN 'Cannot execute sp_Util_AddLinkServer.'

			WHEN 18 THEN 'Cannot INSERT INTO mapExecuteStatements.'

			ELSE 'Unknown error occured.'
		END

	ROLLBACK TRANSACTION Update_CampusPersonID_Trans

	RAISERROR(@vcMsg, 16, 1)

	RETURN




GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

