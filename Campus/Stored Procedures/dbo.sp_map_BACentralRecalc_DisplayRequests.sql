   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_map_BACentralRecalc_DisplayRequests]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_map_BACentralRecalc_DisplayRequests]
GO



CREATE PROCEDURE [dbo].[sp_map_BACentralRecalc_DisplayRequests]
						(
						@intmccLoginID				as int
						)


AS


/******************************************************************
Purpose :	This Proc will return a list of the top X number of 
			recalc requests submitted by a particular logon
			
			
			
		
			

Inputs  :   EmployersID,
			JobID
		
Returns :   None

Authors	:	Richard W Collins		04/10/2007		ITG #48270

History:	
		
		
Notes:		

Sample:


DECLARE @intmccLoginID as int


SET @intmccLoginID = xx


EXEC 	sp_map_BACentralRecalc_DisplayRequests  @intmccLoginID
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @varSQL as varchar(8000)
/*

DECLARE @intmccLoginID as int

SET @intmccLoginID = 40

*/


SET NOCOUNT ON


SELECT	TOP 50
	ProcessFlag,
	mccLoginID,
	BA.EmployersID,
	E.[Name] as EmployerName,
	PlanYear,
	ProductsID,
	OptionsID,
	eeCoverageLevelsID,
	eeClassID,
	EmployersLocationID,
	ScheduleDate,
	StartDate,
	EndDate,
	TotalElections,
	RecalculatedElections
FROM
	BACentralRecalc BA
		INNER JOIN Employers E
			ON E.[EmployersID] = BA.[EmployersID]
WHERE	
	BA.[mccLoginID] = @intmccLoginID
		

SET NOCOUNT OFF





GO

