SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_update_CampusDependentsID    Script Date: 4/5/2002 10:25:45 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_update_CampusDependentsID]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_update_CampusDependentsID]
GO

CREATE PROCEDURE [dbo].[sp_update_CampusDependentsID]
	@intOldID	int,
	@intNewID	int

/******************************************************************
Purpose :   This stored procedure will update the CampusDependentsID 
			field in Dependents and DependentCoverage tables

Inputs  :	@intOldDependentID	original Mapper DependentsID
			@intNewDependentID	the new DependentsID that was just inserted into Campus

Returns :   NONE

Authors :	Hung Bui	08/01/2001	Created
			Hung Bui	06/03/2002	Changed code for 4.0
			Hung Bui	07/18/2002	Changed code for 4.5
			Hung Bui	03/20/2003	Changed code for 5.0
			Thuy Bui	02/21/2006	Update ChangeFlag to 'I'
*******************************************************************/

AS

DECLARE @vcMsg	varchar(255)

SET NOCOUNT ON

DECLARE @intErrNo	int


BEGIN TRANSACTION Update_CampusDependentsID_Trans


-- Update Dependents table
UPDATE	Dependents50
SET		CampusDependentsID = @intNewID,
		ChangeFlag = 'I'
WHERE	DependentsID = @intOldID

IF @@ERROR != 0 
	BEGIN
		SET @intErrNo = 1

		GOTO ERRORHANDLER
	END


-- Update DependentCoverage table
UPDATE	AppDependentCoverage50
SET		CampusDependentsID = @intNewID
WHERE	DependentsID = @intOldID

IF @@ERROR != 0 
	BEGIN
		SET @intErrNo = 2

		GOTO ERRORHANDLER
	END


-- Update BeneficiaryCoveragePercents table
UPDATE	BeneficiaryCoveragePercents50
SET		CampusDependentsID = @intNewID
WHERE	DependentsID = @intOldID

IF @@ERROR != 0 
	BEGIN
		SET @intErrNo = 3

		GOTO ERRORHANDLER
	END


-- Update DependentsAdditionalInfo50 table
UPDATE	DependentsAdditionalInfo50
SET		CampusDependentsID = @intNewID
WHERE	DependentsID = @intOldID

IF @@ERROR != 0 
	BEGIN
		SET @intErrNo = 4

		GOTO ERRORHANDLER
	END


-- Update DependentCOBCoverage50 table
UPDATE	DependentCOBCoverage50
SET		CampusDependentsID = @intNewID
WHERE	DependentsID = @intOldID

IF @@ERROR != 0 
	BEGIN
		SET @intErrNo = 4

		GOTO ERRORHANDLER
	END


COMMIT TRANSACTION Update_CampusDependentsID_Trans

RETURN

ERRORHANDLER:
	SELECT @vcMsg =
		CASE @intErrNo
			WHEN 1 THEN 'Cannot update CampusDependentsID for Dependents50 table.'

			WHEN 2 THEN 'Cannot update CampusDependentsID for AppDependentCoverage50 table.'

			WHEN 3 THEN 'Cannot update CampusDependentsID for BeneficiaryCoveragePercents50 table.'

			WHEN 4 THEN 'Cannot update CampusDependentsID for DependentsAdditionalInfo50 table.'

			WHEN 5 THEN 'Cannot update CampusDependentsID for DependentCOBCoverage50 table.'

			ELSE 'Unknown error occured.'
		END

	ROLLBACK TRANSACTION Update_CampusDependentsID_Trans

	RAISERROR(@vcMsg, 16, 1)

	RETURN









GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

