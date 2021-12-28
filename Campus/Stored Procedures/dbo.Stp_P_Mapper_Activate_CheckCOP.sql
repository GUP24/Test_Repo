if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_P_Mapper_Activate_CheckCOP]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Stp_P_Mapper_Activate_CheckCOP]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE [dbo].[Stp_P_Mapper_Activate_CheckCOP]

AS

/********************************************************************************
FOR:	MAPPER - Check to see if COP is used and if so evaluate / schedule Mapper Job
		for pointing jobs at COP vs. PROD Campus.
		
				
CAMPUS VERSION: 7.52010
DATE CREATED:	[11/07/2007]
AUTHOR: 	[Richard Collins]

MODIFICATION HISTORY:
DATE		MODIFIED BY			DESCRIPTION
12/10/2007	Richard Collins		Added IF @@ERROR = 0 Condition prior to setting up for COP usage
10/02/2008  Richard Collins		Modified to update for SQL 2005
________________________________________________________________________________

********************************************************************************/


DECLARE @varDte as varchar(10)


-- If we are using COP as Outbound Source for Mapper Jobs then 
-- Evaulate COP and determine if it was successfully restored from Production
IF EXISTS
		(
			-- Check to ensure the mark on Production was sucessfully backed-up & restored
			-- to Campus_Snapshot by checking the date is from today past midnight
			SELECT 	*
			FROM 	[Campus_Snapshot].[dbo].MapperSettings cop
			WHERE	cop.Settingname = 'MapperBackup'
			AND		CAST(cop.SettingValue as datetime) > cast(convert(varchar,getdate(),101) + ' 00:00:00.000' as datetime)
		)
BEGIN

	IF @@ERROR = 0 
	BEGIN
		-- COP was restored from Production, schedule Mapper job
		-- to point Outbound Source at COP Campus
		SELECT @varDte = Convert(varchar,getdate(),101)

		INSERT INTO [Mapper].[dbo].mapJobsQueue (mapEmployersID, mapJobsID, ScheduledDate, ScheduledTime, mapJobsFrequencyTypeID, Status, ReSchedule, TablesID)
		VALUES (1001, 1052, @varDte, '4:05:00 AM',10, 1, 0, null)
	END
END



GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
