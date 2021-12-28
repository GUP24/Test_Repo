SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_LinkedServerInfo    Script Date: 4/5/2002 10:25:41 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_LinkedServerInfo]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_LinkedServerInfo]
GO

CREATE PROCEDURE [dbo].[sp_get_LinkedServerInfo]
	@intmapJobsID	int

/******************************************************************
Purpose :   This stored procedure will retrieve information for a LinkedServer

Inputs  :		@intmapJobsID	Job ID   

Returns :   	None

Authors :	Hung Bui		Created		07/27/2001
*******************************************************************/

AS

SET NOCOUNT ON

DECLARE @vcDirection 	varchar(3)
DECLARE @intSourceServerID 	int
DECLARE @intDestServerID 	int
DECLARE @intServerID 	int

-- Get the Linked Server Information from mapJobs and mapServerAddresses
SELECT 	@vcDirection = Direction,
		@intSourceServerID = SourceServerAddressID,
		@intDestServerID = DestServerAddressID

FROM 		mapJobs

WHERE 	mapJobsID = @intmapJobsID

IF UPPER(LTRIM(RTRIM(@vcDirection))) = 'IN'
	SET @intServerID = @intDestServerID
ELSE
	SET @intServerID = @intSourceServerID

SELECT 	ServerName, 
		DatabaseName, 
		UserName, 
		Password, 
		CurrentDatabase

FROM 		mapServerAddresses 

WHERE 	mapServerAddressesID = @intServerID

RETURN



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

