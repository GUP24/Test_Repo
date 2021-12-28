SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_PersonCoverageID]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_PersonCoverageID]
GO
/******************************************************************************************
PROCEDURE NAME:	stp_PersonCoverageID
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/14/2002
DESCRIPTION:	Calculates PersonCoverageID by comparing 3 tables
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE [dbo].[stp_PersonCoverageID]
(
	@intPersonsID	INT,
	@intProductsID	INT,
	@intEmployersID	INT,
	@intPerCovID	INT	OUTPUT
)
WITH ENCRYPTION
AS

DECLARE	@intCovID 	INT
DECLARE	@intCovID1 	INT
DECLARE	@intCovID2 	INT
DECLARE	@intCovID3 	INT

SELECT @intCovID1 = (SELECT Distinct PersonsCoverageID 
			FROM PersonCoverage 
			WHERE Personsid = @intPersonsID
			AND ProductsID = @intProductsID
			AND EmployersID = @intEmployersID)

IF @intCovID1 IS NULL
BEGIN
	SELECT @intCovID2 = (SELECT Distinct PersonsCoverageID 
				FROM AppPersonCoverage 
				WHERE Personsid = @intPersonsID
				AND ProductsID = @intProductsID
				AND EmployersID = @intEmployersID)
	IF @intCovID2 IS NULL
	BEGIN
		SELECT @intCovID3 = (SELECT Distinct PersonsCoverageID 
					FROM PendingPersCoverage 
					WHERE Personsid = @intPersonsID
					AND ProductsID = @intProductsID
					AND EmployersID = @intEmployersID)
		IF @intCovID3 IS NULL
		BEGIN
			EXEC stp_MaxPersonCoverageID_CYSave @intPerCovID OUTPUT
			SELECT @intPerCovID = @intPerCovID 
		END 
		ELSE
		BEGIN
			SELECT @intPerCovID = @intCovID3
		END
	END
	ELSE
	BEGIN
		SELECT @intPerCovID = @intCovID2
	END

END
ELSE
BEGIN
	SELECT @intPerCovID = @intCovID1
END

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
GRANT  EXECUTE  ON [dbo].[stp_PersonCoverageID]  TO [eeCampus]
GO