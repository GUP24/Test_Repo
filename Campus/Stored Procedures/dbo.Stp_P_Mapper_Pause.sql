if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_P_Mapper_Pause]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Stp_P_Mapper_Pause]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE [dbo].[Stp_P_Mapper_Pause]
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
10/02/2008	Richard Collins		Hardcoded Mapper database name since process is now run from RT Campus only.
________________________________________________________________________________

********************************************************************************/



DECLARE @varSQL as nvarchar(4000) 


SET @varSQL = 'EXEC Mapper..sp_set_JobSchedulerStatus ' + Cast(@intActive as nvarchar)

execute sp_executesql @varSQL



GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
