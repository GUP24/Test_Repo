IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[stp_U_PremiumProcessingSchedule]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_U_PremiumProcessingSchedule]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_U_PremiumProcessingSchedule
	@intEmployersID int,
	@intAuditLogonID int
AS

/**********************************************************************************************************************************************
--ProcedureName	: stp_U_PremiumProcessingSchedule
	-- Purpose	: Update CurrentPaidThroughDate after the engine runs
	-- Notes	: Release 6.5
	-- Created By	: Carlis Knight
	-- Created On	: 2/10/2005

	-- Modifications:
	
	Date			Name			Description

**********************************************************************************************************************************************/

SET NOCOUNT ON

--Begin Test Data
--Declare @intEmployersID int
--Set @intEmployersID = 1
--End Test Data

--Begin Declaration Section
Declare @dtPreviousCurrent smalldatetime
--End Declaration Section

--Begin Variable Initilization
Set @dtPreviousCurrent = dateadd(dd,-1,DATEADD(mm,DATEDIFF(mm,0,getdate()),0))
--End Variable Initilization

BEGIN
	UPDATE	PremiumProcessingSchedule
	SET	CurrentPaidThroughDate = @dtPreviousCurrent
	WHERE	EmployersID = @intEmployersID
END

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO