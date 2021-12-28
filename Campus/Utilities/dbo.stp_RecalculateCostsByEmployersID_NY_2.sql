create procedure stp_RecalculateCostsByEmployersID_NY_2	(@intEmployersID	AS int)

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
**							Richard W Collins - 10/31/2005 - Modified to use updated Recalc Cost SP
**
**							Richard W Collins - 11/28/2005 - Modified to calculate all persons for each product
*/

set nocount on

-- DECLARE @intEmployersID		AS int
DECLARE @intProductsID 		AS int
DECLARE @intAuditLogonID 	AS int
DECLARE @intEventID 		AS int

-- SET @intEmployersID = 16
SET @intAuditLogonID = -99
SET @intEventID = 35

DECLARE Csr cursor for

select	ProductsID
from   	Products
where 	EmployersID = @intEmployersID
ORDER BY
		ProductsID

OPEN Csr

FETCH NEXT FROM Csr INTO @intProductsID

WHILE (@@fetch_status <> -1)
BEGIN

    IF (@@fetch_status <> -2)

    BEGIN
		-- PRINT CAST(@intProductsID AS varchar) + ', ' + CAST(@intAuditLogonID AS varchar) + ', ' + CAST(@intEventID AS varchar)
		EXEC Stp_p_ReCalculateCost	0, -- All Persons
									@intProductsID, -- Current product
									2, -- Next Year
									0, -- Display Flag
									@intAuditLogonID -- AuditLogonID
    END

    FETCH NEXT FROM Csr INTO @intProductsID
    
END

CLOSE Csr
DEALLOCATE Csr


END
go