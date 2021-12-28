if exists (select * from sysobjects where id = object_id(N'[dbo].[task_Mapper_Activate]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[task_Mapper_Activate]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.task_Mapper_Activate
AS

/********************************************************************************
FOR:		Task Procedure for Activating Mapper Job Scheduler as needed for nightly processing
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

