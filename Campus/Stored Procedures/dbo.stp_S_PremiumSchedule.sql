IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[stp_S_PremiumSchedule]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_S_PremiumSchedule]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_S_PremiumSchedule
AS


/**********************************************************************************************************************************************
--ProcedureName	: stp_S_PremiumSchedule
	-- Purpose	: Used by Engine for a list of employers to schedule and the stp to run
	-- Notes	: Release 6.5
	-- Created By	: Carlis Knight
	-- Created On	: 1/13/2005

	-- Modifications:
	
	Date			Name			Description

**********************************************************************************************************************************************/
-- Begin Variable Declaration Section
DECLARE @intBegin int, @intEnd int
-- End Variable Declaration Section

-- Begin Variable Initilization Section
SET @intBegin =	datepart(dd,dateadd(dd,-6,getdate()))
SET @intEnd = datepart(dd,getdate())
-- End Variable Initilization Section
BEGIN
	SET NOCOUNT ON

	SELECT 	EmployersID,StoredProcedure
	FROM 	PremiumProcessingSchedule
	WHERE	ProcessDate Between @intBegin AND @intBegin + 6
		OR ProcessDate Between @intEnd - 6 AND @intEnd
	ORDER BY ProcessDate
END

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

