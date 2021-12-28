if exists (select * from sysobjects where id = object_id(N'[dbo].[Rpt_GetMultiLevelCovDesc]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_GetMultiLevelCovDesc]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


/**************************************************************************************************
FOR:		Reporting
CAMPUS VERSION:	5.5 
DATE CREATED:	05/12/2004 
AUTHOR: 	Al LaMontagne
DESCRIPTION:	Retrieve coverage description on multi-level product election		
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________

***************************************************************************************************/


CREATE PROCEDURE dbo.Rpt_GetMultiLevelCovDesc 
(@EmployersID int, @ProductsID int, @OptionsID int, @PersonsCovID int, @FutEff int, @CovDesc varchar(200) Output)

AS

DECLARE @LevelName varchar(100)
DECLARE @LevelFlag int


IF @FutEff = 0
BEGIN
   DECLARE curOptLevels CURSOR FAST_FORWARD FOR 
   SELECT DISTINCT O.LevelName, O.LevelFlag
   FROM OptionsLevels O INNER JOIN PersonsLevelCoverage P
   ON P.OptionsLevelsID = O.OptionsLevelsID
   AND P.LevelFlag = O.LevelFlag
   WHERE O.EmployersID = @EmployersID 
   AND O.ProductsID = @ProductsID
   AND O.OptionsID = @OptionsID
   AND O.VolumeFlag = 0
   AND P.PersonsCoverageID = @PersonsCovID
   ORDER BY O.LevelFlag   
END
ELSE
BEGIN
   DECLARE curOptLevels CURSOR FAST_FORWARD FOR 
   SELECT DISTINCT O.LevelName, O.LevelFlag
   FROM OptionsLevels O INNER JOIN AppPersonsLevelCoverage P
   ON P.OptionsLevelsID = O.OptionsLevelsID
   AND P.LevelFlag = O.LevelFlag
   WHERE O.EmployersID = @EmployersID 
   AND O.ProductsID = @ProductsID
   AND O.OptionsID = @OptionsID
   AND O.VolumeFlag = 0
   AND P.PersonsCoverageID = @PersonsCovID
   ORDER BY O.LevelFlag  
END
OPEN curOptLevels
FETCH NEXT FROM curOptLevels INTO @LevelName, @LevelFlag
WHILE @@FETCH_STATUS = 0
BEGIN
   SET @CovDesc = @CovDesc + @LevelName + '/'
   FETCH NEXT FROM curOptLevels INTO @LevelName, @LevelFlag      
END
IF LEN(@CovDesc) > 0
   SET @CovDesc = SUBSTRING(@CovDesc, 1, LEN(@CovDesc) - 1)
CLOSE curOptLevels
DEALLOCATE curOptLevels


GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_GetMultiLevelCovDesc]  TO [eeCampus]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_GetMultiLevelCovDesc]  TO [Campus_Reports]
GO
