SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_GetDependentCoverageID]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
DROP PROCEDURE [dbo].[stp_GetDependentCoverageID]
GO
/******************************************************************************************
PROCEDURE NAME:	stp_GetDependentCoverageID
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/11/2002
DESCRIPTION:	finds DependentcoveragesID by comparing 2 tables
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------

********************************************************************************************/
CREATE PROCEDURE [dbo].[stp_GetDependentCoverageID]
(
	@intDependentID	INT,
	@intPersonCovID	INT,
	@intDepCovId	INT OUTPUT
)
WITH ENCRYPTION
AS
DECLARE @intDepCovID1	INT
DECLARE @intDepCovID2 	INT
DECLARE @intDepCovID3 	INT
DECLARE @intDepCovID4 	INT

SELECT @intDepCovID1 = (SELECT ISNULL(MAX(DependentCoveragesID) +1 ,1 ) MaxVal  
			FROM AppDependentCoverage)

SELECT @intDepCovID4 = (SELECT ISNULL(MAX(DependentCoveragesID) +1 ,1 ) MaxVal  
			FROM DependentCoverage)

if @intDepCovID1 < @intDepCovID4 
	Set @intDepCovID1 = @intDepCovID4

SELECT @intDepCovID2 = (SELECT DISTINCT DependentCoveragesID 
			FROM DependentCoverage 
			WHERE DependentsID = @intDependentID
			AND PersonsCoverageID = @intPersonCovID)

SELECT @intDepCovID3 = (SELECT DISTINCT DependentCoveragesID 
			FROM AppDependentCoverage 
			WHERE DependentsID = @intDependentID
			AND PersonsCoverageID = @intPersonCovID)
--Select 'MaxID', @intDepCovID1, 'DepCovID', @intDepCovID2, 'DepCovID from App', @intDepCovID3
IF @intDepCovID2 IS NULL
BEGIN
	IF @intDepCovID3 IS NULL
	BEGIN
		SELECT @intDepCovId = @intDepCovID1
	END
	ELSE
	BEGIN
		SELECT @intDepCovId = @intDepCovID3
	END	
END
ELSE
BEGIN
	SELECT @intDepCovId = @intDepCovID2
END
   
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
GRANT  EXECUTE  ON [dbo].[stp_GetDependentCoverageID]  TO [eeCampus]
GO