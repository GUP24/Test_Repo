SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_ServerInfoForJob    Script Date: 4/5/2002 10:25:42 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_ServerInfoForJob]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_ServerInfoForJob]
GO

CREATE PROCEDURE [dbo].[sp_get_ServerInfoForJob]
	@intmapEmpsID	int,
	@intmapJobsID	int,
	@intSourceDest	int

/******************************************************************
Purpose :   	This stored procedure will retrieve information for a LinkedServer

Inputs  :		@intmapEmpsID		EmployersID
		@intmapJobsID		Job ID   
		@intSourceDest		0 == Source Server
					1 == Destination Server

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

IF @intSourceDest = 0
	SET @intServerID = @intSourceServerID
ELSE
	SET @intServerID = @intDestServerID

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

