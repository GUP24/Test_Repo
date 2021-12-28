if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_P_Mapper_StartPause]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Stp_P_Mapper_StartPause]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.Stp_P_Mapper_StartPause
	(
		@varMapperDB			varchar(100),
		@intActive				int = 1
	)
AS

/********************************************************************************
FOR:		MAPPER
CAMPUS VERSION: 7.52010
DATE CREATED:	[5/21/2007]
AUTHOR: 	[Richard Collins]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________

********************************************************************************/



DECLARE @varSQL as nvarchar(4000) 


SET @varSQL = 'EXEC ' + Cast(@varMapperDB as Nvarchar) + '.sp_set_JobSchedulerStatus ' + Cast(@intActive as nvarchar)

execute sp_executesql @varSQL



GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
