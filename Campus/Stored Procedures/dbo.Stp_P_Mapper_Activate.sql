if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_P_Mapper_Activate]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Stp_P_Mapper_Activate]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE [dbo].[Stp_P_Mapper_Activate]
	(
		@intUseCOP				int = 1
	)
AS

/********************************************************************************
FOR:	MAPPER - Check to see if COP is used and if so evaluate / schedule Mapper Job
		for pointing jobs at COP vs. PROD Campus.
		
		Activate Mapper Job scheduler on Production regardless
		
CAMPUS VERSION: 7.52010
DATE CREATED:	[5/21/2007]
AUTHOR: 	[Richard Collins]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
10/29/2007	Changed Campus Server 
10/30/2007  Moved Mapper activation to the top of the procedure
11/04/2007	Updated Server address for new server
10/02/2008  Updated for SQL 2005 changes (run from RT App Server)
________________________________________________________________________________

********************************************************************************/


-- Start Production Job Scheduler
EXEC Stp_P_Mapper_Pause 'Mapper', 1


-- If we are using COP as Outbound Source for Mapper Jobs then 
-- Evaulate COP and determine if it was successfully restored from Production
IF(@intUseCOP = 1)
BEGIN

	-- Check COP and Run Mapper job to point at COP if it is good
	EXEC Stp_P_Mapper_Activate_CheckCOP


END



GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
