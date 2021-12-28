if exists (select * from sysobjects where id = object_id(N'[dbo].[task_Mapper_PostNightlyProcess]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[task_Mapper_PostNightlyProcess]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.task_Mapper_PostNightlyProcess
AS

/********************************************************************************
FOR:		Task Procedure for Post Nightly Campus Task Processing for Mapper 
CAMPUS VERSION: [7.52010]
DATE CREATED:	[5/21/2007]
AUTHOR: 	[Richard Collins]

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________
[Date]	   [Your Name]         [Description of Change]

********************************************************************************/

SET NOCOUNT ON

SELECT 	
		SettingValue as [UseCOP]
FROM 	MapperSettings
WHERE 	SettingName = 'MapperUseCOP'
AND		Active = 1

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

