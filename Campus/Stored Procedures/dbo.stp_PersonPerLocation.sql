SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_PersonPerLocation]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_PersonPerLocation]
GO
/******************************************************************************************
PROCEDURE NAME:	stp_PersonPerLocation
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/12/2002
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------

********************************************************************************************/
CREATE PROCEDURE [dbo].[stp_PersonPerLocation]
(
	@intEmpLocID	INT
)
WITH ENCRYPTION
AS

SELECT * 
FROM 	persons P, 
	Classes C, 
	EmployersLocation E 
WHERE P.eeClassID = C.eeClassID 
AND E.EmployersLocationID = P.EmployersLocationID 
AND C.EmployersID = E.EmployersID 
AND P.eeClassID = C.eeClassID 
AND P.EmployersLocationID = @intEmpLocID
AND P.TerminationDate IS NULL
ORDER BY LastName, FirstName
    
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
GRANT  EXECUTE  ON [dbo].[stp_PersonPerLocation]  TO [eeCampus]
GO