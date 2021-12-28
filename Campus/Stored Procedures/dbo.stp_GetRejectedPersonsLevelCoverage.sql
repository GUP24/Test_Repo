if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[stp_GetRejectedPersonsLevelCoverage]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_GetRejectedPersonsLevelCoverage]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

/******************************************************************************************
PROCEDURE NAME:	stp_GetRejectedPersonsLevelCoverage
AUTHOR:		subhash darisipudi
DATE CREATED:	9/14/2004
DESCRIPTION:	Returns Rejected coverage level details
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE [dbo].[stp_GetRejectedPersonsLevelCoverage]
(
	@iPersonsCoverageID INT,
	@iEmployersID 	INT, 
	@iRecordID 	INT, 
	@iRejectedTableID INT,
	@iCYNYFlag	INT
)
AS
SET NOCOUNT ON

SELECT 	Distinct CASE OLText.LevelTypeFlag
		WHEN 0 THEN OL.LevelName 
		WHEN 2 THEN "$" + convert(varchar,RPLC.LevelAmount)
		ELSE OL.LevelName
	END AS LevelName,
	OL.LevelFlag
FROM 	RejectedPersonsLevelCoverage RPLC 
	INNER JOIN OptionsLevels OL ON RPLC.OptionsLevelsID = OL.OptionsLevelsID And RPLC.EmployersID = OL.EmployersID 
	INNER JOIN OptionsLevelsText OLText ON OL.LevelFlag = OLText.LevelFlag And OL.EmployersID = OLText.EmployersID And OL.ProductsID =  OLText.ProductsID
WHERE	RPLC.PersonsCoverageID = @iPersonsCoverageID
	And RPLC.CoverageRecordID = @iRecordID
	And RPLC.EmployersID = @iEmployersID
	And RejectedTableID = @iRejectedTableID
	And CYNYFlag = @iCYNYFlag
ORDER BY OL.LevelFlag


GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

