SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_update_CampusPersonCOBCoverageID    Script Date: 4/5/2002 10:25:45 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_update_CampusPersonCOBCoverageID]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_update_CampusPersonCOBCoverageID]
GO

CREATE PROCEDURE [dbo].[sp_update_CampusPersonCOBCoverageID]
	@intOldID	int,
	@intNewID	int

/******************************************************************
Purpose :   This stored procedure will update the CampusPersonCOBCoverageID field in 
			CampusPersonCOBCoverageID table	for records that have PersonCOBCoverageID equal to 
			@intOldID

Inputs  :	@intOldID	original Mapper PersonCOBCoverageID
			@intNewID	the new PersonCOBCoverageID that was just inserted into Campus

Returns :   NONE

Authors :	Hung Bui	07/19/2002	Created
			Hung Bui	03/20/2003	5.0
			Thuy Bui	02/21/2006	Update ChangeFlag to 'I'
*******************************************************************/

AS

DECLARE @vcMsg	varchar(255)

SET NOCOUNT ON

DECLARE @intErrNo		int

-- Update PersonCOBCoverage50 table
UPDATE	PersonCOBCoverage50
SET		CampusPersonCOBCoverageID = @intNewID,
		ChangeFlag = 'I'
WHERE	PersonCOBCoverageID = @intOldID

IF @@ERROR != 0 
	BEGIN
		SET @intErrNo = 1

		GOTO ErrorHandler
	END


-- Update PersonCOBCoverage50 table
UPDATE	DependentCOBCoverage50
SET		CampusPersonCOBCoverageID = @intNewID
WHERE	PersonCOBCoverageID = @intOldID

IF @@ERROR != 0 
	BEGIN
		SET @intErrNo = 2

		GOTO ErrorHandler
	END


RETURN

ERRORHANDLER:
	SELECT @vcMsg =
		CASE @intErrNo
			WHEN 1 THEN "Cannot update CampusPersonCOBCoverageID for PersonCOBCoverage50 table."

			WHEN 2 THEN "Cannot update CampusPersonCOBCoverageID for DependentCOBCoverage50 table."

			ELSE "Unknown error occured."
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN




GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

