SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_br_ChangeDateFormat    Script Date: 4/5/2002 10:25:30 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_br_Consolidate_to_Date]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_br_Consolidate_to_Date]
GO



CREATE procedure [dbo].[sp_br_Consolidate_to_Date]
							(
							@intJobsId 		int,
					     	@varConsolidateDate 	varchar(25)
					     	)
						
/******************************************************************
Purpose :   This stored procedure will modify a job's Consolidation logic in the registy key to 
			provide consolidation up to a certain date.
			
			For Example, we could set up a job to run this BR to consolidate to 12/31/2005
			
			sp_br_Consolidate_to_Date @intJobsID, '12/31/2005' will consolidate all coverage prior to 1/1/2006
			
			The stored procedure will update the ConsolidatePlusDay value to the # of days before 1/1/2006.
			
			Please note if you are past the date of consolidation this Business rule will set the 
			ConsolidatePlusDay = 0.
			
			Examples:
			
			Today:		Consolidate:	ConsolidatePlusDay:
			12/1/2005	12/2/2005				1
			12/2/2005	12/2/2005				0
			12/3/2005	12/2/2005				0
			
			It is required that only ConsolidatePlusDay be present in the job registry AND that no other consolidation logic is being used
			
			(Cannot use ConsolidatePlusMonth or ConsolidatePayroll, these need to be set to 0 or removed.)
			

Inputs  :   JobID
			
		
		
		intCONVERTCode	--Use standard Date Convert Codes or one of the following
			999	mmddyyyy
				
Returns :   	None
*******************************************************************/

AS


DECLARE @varSQL		varchar(2000)

SET NOCOUNT ON

SELECT @varSQL = CASE @intCONVERTCode
		WHEN	999 THEN	-- mmddccyy
					'UPDATE [' + @varTableName + ']' +
					' SET [' + @varFieldName + '] = 
						SUBSTRING(CONVERT(varchar, CAST([' + @varFieldName + '] as datetime),101), 1, 2) + 
						SUBSTRING(CONVERT(varchar, CAST([' + @varFieldName + '] as datetime),101), 4, 2) + 
						SUBSTRING(CONVERT(varchar, CAST([' + @varFieldName + '] as datetime),101), 7, 4)' +
					' WHERE mapJobsID = ' + CAST(@intJobsID as varchar) +
						' AND ([' + @varFieldName + '] IS NOT NULL OR LTRIM(RTRIM(LEN([' + @varFieldName + '])))>0)' +
						' AND ISDATE([' + @varFieldName + ']) = 1'
		WHEN	1000 THEN	-- mm/dd/ccyy hh:mm:ss (24h)
								'UPDATE	[' + @varTableName + ']
								SET 	[' + @varFieldName + '] = 
										CONVERT(varchar, CAST([' + @varFieldName + '] as datetime),101) + '' '' + 
										CONVERT(varchar, CAST([' + @varFieldName + '] as datetime),108)
								WHERE mapJobsID = ' + CAST(@intJobsID as varchar) + '
								AND [' + @varFieldName + '] IS NOT NULL
								AND ISDATE([' + @varFieldName + ']) = 1'
		ELSE 
					'UPDATE [' + @varTableName + ']' +
					' SET [' + @varFieldName + '] = 
						CONVERT(varchar, CAST([' + @varFieldName + '] as datetime),' + CAST(@intCONVERTCode as varchar) + ')' +
					' WHERE mapJobsID = ' + CAST(@intJobsID as varchar) +
						' AND [' + @varFieldName + '] IS NOT NULL' +
						' AND ISDATE([' + @varFieldName + ']) = 1'
		END


--print @varSQL		
EXEC(@varSQL)


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

