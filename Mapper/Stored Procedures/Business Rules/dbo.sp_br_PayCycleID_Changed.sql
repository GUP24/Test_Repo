/****** Object:  Stored Procedure dbo.sp_br_PayCycleID_Changed    Script Date: 2002-06-14 3:15:01 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_br_PayCycleID_Changed]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_br_PayCycleID_Changed]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_br_PayCycleID_Changed    Script Date: 2002-04-30 10:55:29 AM ******/
CREATE procedure [dbo].[sp_br_PayCycleID_Changed](	@intmapEmployersID	AS int,
													@intmapJobsID		AS int)

as

BEGIN

/*
** PRODUCTION DATE:
**
** CREATION DATE:			04/29/2002
** AUTHOR: 					Hung Bui
** PURPOSE: 				Recalculate cost if PayCycleID changed
**
** MODIFICATION HISTORY:	Hung Bui	06/21/2002	Added code for mapServerAddressesID
							C. Ricahrds	07/29/2003	Changed tables to 50
							Thuy Bui	06/21/2004	Added FAST_FORWARD to cursor creation
**
*/

set nocount on

DECLARE @intLSServerAddressesID	int
DECLARE @intPersonsID			int
DECLARE @intOldPaycleID			int
DECLARE @intNewPaycleID			int
DECLARE	@intAuditLogonID		int
DECLARE @intEventID				int

DECLARE @varLSServerName		varchar(255)
DECLARE @varLSDatabaseName		varchar(255)

DECLARE @varSQL					varchar(8000)


--SET @intLSServerAddressesID = 99
SET @intAuditLogonID = -99
SET @intEventID = 35

/*
Get the Linked Server ID
*/
SELECT	@intLSServerAddressesID = DestServerAddressID
FROM	mapJobs
WHERE	mapJobsID = @intmapJobsID


DECLARE Csr cursor FAST_FORWARD for

select 	PC.PersonsID, PC.PayCycleID, P.PayCycleID
from   	Persons50 AS P
		INNER JOIN PersonsCampus AS PC ON P.CampusPersonsID = PC.PersonsID
where 	P.mapEmployersID = @intmapEmployersID
and		P.mapJobsID = @intmapJobsID
and		P.PayCycleID != PC.PayCycleID


OPEN Csr

FETCH NEXT FROM Csr INTO @intPersonsID, @intOldPaycleID, @intNewPaycleID

WHILE (@@fetch_status <> -1)
BEGIN

    IF (@@fetch_status <> -2)

    BEGIN
    	/*
    	-- Set up statement to call RecalculateCostsByPerson stored procedure
		SET @varSQL = 'EXEC stp_RecalculateCostsByPerson ' + CAST(@intPersonsID AS varchar) + ', ' + CAST(@intAuditLogonID AS varchar) + ', ' + CAST(@intEventID AS varchar)

		INSERT INTO mapExecuteStatements 
			(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
			Values (@intmapEmployersID, @intmapJobsID, @intLSServerAddressesID, @varSQL, 0)
		*/
		
    	-- Set up statement to call RecalculateCostsByPerson stored procedure
		SET @varSQL = '
			EXEC util_RecalcFSACosts_PayCycleChange ' + 
					CAST(@intPersonsID AS varchar) + ', ' +
					CAST(@intOldPaycleID AS varchar) + ', ' +
					CAST(@intNewPaycleID AS varchar) + ', -99
			'

		INSERT INTO mapExecuteStatements 
			(mapEmployersID, mapJobsID, mapServerAddressesID, SQL, Completed) 
			Values (@intmapEmployersID, @intmapJobsID, @intLSServerAddressesID, @varSQL, 0)
	END

	FETCH NEXT FROM Csr INTO @intPersonsID, @intOldPaycleID, @intNewPaycleID
    
END

CLOSE Csr
DEALLOCATE Csr

END








GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

