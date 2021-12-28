create procedure stp_RecalculateCostsByEmployersID_NY	(@intEmployersID	AS int)

as

BEGIN

/*
** PRODUCTION DATE:
**
** CREATION DATE:			06/04/2002
** AUTHOR: 					Hung Bui
** PURPOSE: 				To recalculate costs for all employees of a company
**
** MODIFICATION HISTORY
**
*/

set nocount on

-- DECLARE @intEmployersID		AS int
DECLARE @intPersonsID 		AS int
DECLARE @intAuditLogonID 	AS int
DECLARE @intEventID 		AS int

-- SET @intEmployersID = 16
SET @intAuditLogonID = -99
SET @intEventID = 35

DECLARE Csr cursor for

select	PersonsID
from   	Persons 
where 	EmployersID = @intEmployersID
ORDER BY
		PersonsID

OPEN Csr

FETCH NEXT FROM Csr INTO @intPersonsID

WHILE (@@fetch_status <> -1)
BEGIN

    IF (@@fetch_status <> -2)

    BEGIN
		-- PRINT CAST(@intPersonsID AS varchar) + ', ' + CAST(@intAuditLogonID AS varchar) + ', ' + CAST(@intEventID AS varchar)
		EXEC dbo.stp_RecalculateCostsByPerson_NextYear	@intPersonsID, @intAuditLogonID, @intEventID
    END

    FETCH NEXT FROM Csr INTO @intPersonsID
    
END

CLOSE Csr
DEALLOCATE Csr


END
go