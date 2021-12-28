IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[stp_ReportCountForAdmin]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_ReportCountForAdmin]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_ReportCountForAdmin
	@AdminID int, @Count int output

AS

/**********************************************************************************************************************************************
	--ProcedureName	: stp_ReportCountForAdmin
		-- Purpose	: Count of reports plus data extracts configured for an admin
		-- Notes	: TD # 1447
		-- Created By	: Carlis Knight
		-- Created On	: 8/30/2004

		-- Modifications	:
	
	Date			Name			Description

**********************************************************************************************************************************************/

--Begin Test Code 
--Declare @AdminID int, @Count int
--Select @AdminID = 122
-- End Test Code


--Begin Variable Declaration
declare @rptCount int, @deCount int
--End Variable Declaration

--Begin Variable Initialization
Set @rptCount = 0
Set @deCount = 0
--End Variable Initialization

BEGIN
	SET NOCOUNT ON
	select @rptCount = count(*) 
	from reportsDescAdministrator 
	where administrationID=@AdminID 
	
	select @deCount = count(*) 
	from dataExtractAdmin 
	where administrationID=@AdminID
	
	Set @Count = @rptCount + @deCount
END

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO