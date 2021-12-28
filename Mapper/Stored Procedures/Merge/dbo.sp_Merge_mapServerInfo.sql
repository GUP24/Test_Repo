--EXEC DBA.StageToDBO


CREATE procedure [STAGE].[sp_Merge_mapServerInfo]
	(
		@intJobsID 				int							,
		@varMapperServerName 	varchar(50) 		OUTPUT	,
		@varMapperDBName 		varchar(50)  		OUTPUT	,
		@varDestServerName 		varchar(50) 		OUTPUT	,
		@varDestDBName 			varchar(50) 		OUTPUT	,
		@varDestDBName2 		varchar(50) 		OUTPUT	,
		@varSSISServerName 		varchar(50) 		OUTPUT

	)
					     
						
/******************************************************************
Purpose :   Returns the record from the Server Addresses holding the 
			Mapper Server and Database Name, Campus (DestDB)
			and Campus_Inc (DestDB2) and SSIS Server to the BAMerge.DLL
			

Inputs  :   JobID
			
				
Author	:	Richard W Collins 		04/21/2008	TD# 3457 (BAEDI) and ITG #102768

History:	

Notes:		

Sample:

DECLARE	@intJobsID	int
DECLARE	@varMapperServerName	varchar(50)
DECLARE	@varMapperDBName		varchar(50)
DECLARE	@varDestServerName		varchar(50)
DECLARE	@varDestDBName			varchar(50)
DECLARE	@varDestDBName2			varchar(50)
DECLARE	@varSSISServerName		varchar(50)

SET @intJobsID = 1305

EXEC 	sp_Merge_mapServerInfo 	@intJobsID,
								@varMapperServerName 	OUTPUT,
								@varMapperDBName		OUTPUT,
								@varDestServerName		OUTPUT,
								@varDestDBName			OUTPUT,
								@varDestDBName2			OUTPUT,
								@varSSISServerName		OUTPUT
								
PRINT 	@varMapperServerName						
PRINT 	@varMapperDBName
PRINT 	@varDestServerName
PRINT 	@varDestDBName
PRINT 	@varDestDBName2
PRINT	@varSSISServerName



*******************************************************************/

AS

/*

DECLARE	@intJobsID	int
DECLARE	@varMapperServerName	varchar(50)
DECLARE	@varMapperDBName		varchar(50)
DECLARE	@varDestServerName		varchar(50)
DECLARE	@varDestDBName			varchar(50)
DECLARE	@varDestDBName2			varchar(50)
DECLARE	@varSSISServerName		varchar(50)

SET @intJobsID = 1305


*/

-- Mapper Database name and Server
SELECT 
	@varMapperServerName = ms.ServerName,
	@varMapperDBName	 = ms.DatabaseName
FROM 
	mapJobs mj 
		INNER JOIN mapServerAddresses ms 
			on mj.SourceServerAddressID = ms.mapServerAddressesID
WHERE mapJobsID = @intJobsID


-- Dest (Campus) Database names and Server
SELECT
	@varDestServerName 	= ms.ServerName, 
	@varDestDBName		= ms.DatabaseName,
	@varDestDBName2		= ms.CampusIncDatabaseName
FROM 
	mapJobs mj 
		INNER JOIN mapServerAddresses ms 
			on mj.DestServerAddressID = ms.mapServerAddressesID
WHERE mapJobsID = @intJobsID


-- SSIS Server
SELECT
	@varSSISServerName 	= ms.ServerName
FROM 
	mapJobs mj 
		INNER JOIN mapServerAddresses ms 
			on mj.SSISServerAddressID = ms.mapServerAddressesID
WHERE mapJobsID = @intJobsID

/*

PRINT 	@varMapperServerName						
PRINT 	@varMapperDBName
PRINT 	@varDestServerName
PRINT 	@varDestDBName
PRINT 	@varDestDBName2
PRINT	@varSSISServerName


*/

--EXEC DBA.StageToDBO