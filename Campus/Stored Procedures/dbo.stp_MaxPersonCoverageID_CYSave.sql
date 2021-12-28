SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_MaxPersonCoverageID_CYSave]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_MaxPersonCoverageID_CYSave]
GO
/******************************************************************************************
PROCEDURE NAME:	stp_MaxPersonCoverageID_CYSave
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/12/2002
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------

********************************************************************************************/
CREATE PROCEDURE [dbo].[stp_MaxPersonCoverageID_CYSave]
(
	@intMaxID INT OUTPUT
)
WITH ENCRYPTION
AS
SET NOCOUNT ON
DECLARE @intMaxID1	INT,	
	@intMaxID2	INT,
	@intMaxID3	INT

SELECT @intMaxID1 = (Select ISNULL(MAX(PersonSCoverageID) +1 ,1 ) MaxVal from PersonCoverage)
SELECT @intMaxID2 = (Select ISNULL(MAX(PersonsCoverageID) +1 ,1 ) MaxVal  from AppPersonCoverage)
SELECT @intMaxID3 = (Select ISNULL(MAX(PersonsCoverageID) +1 ,1 ) MaxVal  from PendingPersCoverage) 

SELECT @intMaxID = @intMaxID1
IF @intMaxID2 > @intMaxID
	SELECT @intMaxID = @intMaxID2

IF @intMaxID3 > @intMaxID
	SELECT @intMaxID = @intMaxID3

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
GRANT  EXECUTE  ON [dbo].[stp_MaxPersonCoverageID_CYSave]  TO [eeCampus]
GO
