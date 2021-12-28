If exists (select * from sysobjects where id = object_id(N'[dbo].[stp_FindAllReportLocation]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_FindAllReportLocation]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


CREATE PROCEDURE dbo.stp_FindAllReportLocation
(
	@iEmployersID int
)
WITH ENCRYPTION
AS


/********************************************************************************
FOR:		stp_FindAllReportLocation
CAMPUS VERSION: 
DATE CREATED:	[Date]
AUTHOR: 	[Author Name]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
****************************************************************************/

Select Distinct EL.EmployersLocationID, EL.Name
from EmployersLocation EL 
Where EL.EmployersID = @iEmployersID 

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[stp_FindAllReportLocation]  TO [eeCampus]
GO