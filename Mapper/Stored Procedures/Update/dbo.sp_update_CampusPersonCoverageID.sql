SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_update_CampusPersonCoverageID    Script Date: 4/5/2002 10:25:45 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_update_CampusPersonCoverageID]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_update_CampusPersonCoverageID]
GO

CREATE PROCEDURE [dbo].[sp_update_CampusPersonCoverageID]
	@intOldID			int,
	@intNewID			int,
	@intAppPersCovgID	int

/******************************************************************
Purpose :   This stored procedure will update the CampusPersonCoverageID 
			field in PersonCoverage, and DependentCoverage tables

Inputs  :	@intOldID	original Mapper PersonCoverageID
			@intNewID	the new PersonCoverageID that was just inserted into Campus

Returns :   NONE

Authors :	Hung Bui	08/01/2001	Created
			Hung Bui	06/03/2002	Changed code for 4.0
			Hung Bui	03/14/2003	Changed code for 5.0
			Hung Bui	04/01/2003	Added code for PersonsLevelCoverage50 table
			Thuy Bui	02/21/2006	Update ChangeFlag to 'I'
*******************************************************************/

AS

DECLARE @vcMsg	varchar(255)

SET NOCOUNT ON

DECLARE @intErrNo	int

BEGIN TRANSACTION Update_CampusPCoverageID_Trans

-- Update AppPersonCoverage50 table
UPDATE	AppPersonCoverage50
SET		CampusPersonsCoverageID = CAST(@intNewID AS varchar),
		ChangeFlag = 'I'
WHERE	PersonsCoverageID = @intOldID

IF @@ERROR != 0 
	BEGIN
		SET @intErrNo = 1

		GOTO ErrorHandler
	END


-- Update PendingPersCoverage50 table
UPDATE	PPC
SET		CampusPersonsCoverageID = CAST(@intNewID AS varchar),
		AppPersonRecordID = @intAppPersCovgID
FROM	PendingPersCoverage50 AS PPC
		INNER JOIN AppPersonCoverage50 AS APC ON APC.PersonsCoverageID = PPC.PersonsCoverageID
WHERE	PPC.PersonsCoverageID = @intOldID


-- Update AppDependentCoverage50 table
UPDATE	AppDependentCoverage50
SET		CampusPersonsCoverageID = CAST(@intNewID AS varchar),
		AppPersonRecordID = @intAppPersCovgID
WHERE	PersonsCoverageID = @intOldID

IF @@ERROR != 0 
	BEGIN
		SET @intErrNo = 2

		GOTO ErrorHandler
	END


-- Update PersonsLevelCoverage50 table
UPDATE	PersonsLevelCoverage50
SET		CampusPersonsCoverageID = CAST(@intNewID AS varchar)
WHERE	PersonsCoverageID = @intOldID

IF @@ERROR != 0 
	BEGIN
		SET @intErrNo = 2

		GOTO ErrorHandler
	END


COMMIT TRANSACTION Update_CampusPCoverageID_Trans


RETURN

ERRORHANDLER:
	SELECT @vcMsg =
		CASE @intErrNo
			WHEN 1 THEN 'Cannot update CampusPersonCoverageID for AppPersonCoverage50 table.'

			WHEN 2 THEN 'Cannot update CampusPersonCoverageID for DependentCoverage50 table.'

			WHEN 3 THEN 'Cannot update CampusPersonCoverageID for PersonsLevelCoverage50 table.'

			ELSE 'Unknown error occured.'
		END

	ROLLBACK TRANSACTION Update_CampusPCoverageID_Trans

	RAISERROR(@vcMsg, 16, 1)

	RETURN













GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

