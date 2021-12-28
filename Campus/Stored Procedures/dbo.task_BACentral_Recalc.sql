if exists (select * from sysobjects where id = object_id(N'[dbo].[task_BACentral_Recalc]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[task_BACentral_Recalc]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.task_BACentral_Recalc
AS

/********************************************************************************
FOR:		Task Procedure for BACentral Recalc on Demand
CAMPUS VERSION: [7.48655]
DATE CREATED:	[3/06/2007]
AUTHOR: 	[Richard Collins]

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________
[Date]	   [Your Name]         [Description of Change]

********************************************************************************/

SET NOCOUNT ON

SELECT 	
		BACentralRecalcID,
		EmployersID,
		PlanYear,
		ProductsID,
		OptionsID,
		eeCoverageLevelsID,
		eeClassID,
		EmployersLocationID,
		TotalElections
FROM 	BACentralRecalc
WHERE 	ScheduleDate < getdate()
AND		ProcessFlag = 0
ORDER BY
		TotalElections ASC

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

