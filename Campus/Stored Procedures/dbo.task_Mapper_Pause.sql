if exists (select * from sysobjects where id = object_id(N'[dbo].[task_Mapper_Pause]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[task_Mapper_Pause]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE [dbo].[task_Mapper_Pause]
AS

/********************************************************************************
FOR:		Task Procedure for Pausing Mapper Job Scheduler as needed for nightly processing
CAMPUS VERSION: [7.52010]
DATE CREATED:	[5/21/2007]
AUTHOR: 	[Richard Collins]

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________
10/02/2008	Richard Collins		Modified to hard code Mapper database name since this process only runs from RT Campus

********************************************************************************/

SET NOCOUNT ON

SELECT 	
		'Mapper' as [MapperDB],
		0 as [ActivateScheduler]
FROM 	MapperSettings
WHERE 	SettingName = 'PPP_MapperDB'
AND		Active = 1

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

