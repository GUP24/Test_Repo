SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_update_CampusPendPersonCoverageID    Script Date: 4/5/2002 10:25:45 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_update_CampusPendPersonCoverageID]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_update_CampusPendPersonCoverageID]
GO


CREATE PROCEDURE [dbo].[sp_update_CampusPendPersonCoverageID]
	@intOldID			int,
	@intPendPersCovgID	int

/******************************************************************
Purpose :   This stored procedure will update the CampusPersonCoverageID 
			field in PersonCoverage, and DependentCoverage tables

Inputs  :	@intOldID			original Mapper PersonCoverageID
			@intPendPersCovgID	the new PendingPersCoverageID that was just inserted into Campus

Returns :   NONE

Authors :	Hung Bui	01/04/2002	Created
			Hung Bui	06/03/2002	Changed code for 4.0
			Hung Bui	03/20/2003	Changed code for 5.0
			Thuy Bui	02/21/2006	Update ChangeFlag to 'I'
*******************************************************************/

AS

DECLARE @vcMsg	varchar(255)

SET NOCOUNT ON

DECLARE @intErrNo	int

-- Update PendingPersCoverage50 table
UPDATE	PendingPersCoverage50
SET		PendingPersRecordID = @intPendPersCovgID,
		ChangeFlag = 'I'
WHERE	PersonsCoverageID = @intOldID

IF @@ERROR != 0 
	BEGIN
		SET @intErrNo = 1

		GOTO ErrorHandler
	END

RETURN

ERRORHANDLER:
	SELECT @vcMsg =
		CASE @intErrNo
			WHEN 1 THEN 'Cannot update PendingPersRecordID for PendingPersCoverage50 table.'

			ELSE 'Unknown error occured.'
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

